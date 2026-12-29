import os
from io import BytesIO
from urllib.parse import unquote_plus

import boto3
from botocore.config import Config
from botocore.exceptions import ClientError
from functools import lru_cache
from PIL import Image, ImageOps

region = os.environ["AWS_REGION"]
s3 = boto3.client("s3", region_name=region, config=Config(signature_version="s3v4"))
sns = boto3.client("sns")
dest = os.environ["DEST_BUCKET"]
topic = os.environ["SNS_TOPIC_ARN"]


@lru_cache(maxsize=1)
def destination_client():
    try:
        response = s3.head_bucket(Bucket=dest)
    except ClientError as exc:
        # Object-only permissions can return 403 with the region header.
        response = exc.response
        if not response["ResponseMetadata"]["HTTPHeaders"].get("x-amz-bucket-region"):
            raise
    dest_region = response["ResponseMetadata"]["HTTPHeaders"]["x-amz-bucket-region"]
    return boto3.client(
        "s3",
        region_name=dest_region,
        endpoint_url=f"https://s3.{dest_region}.amazonaws.com",
        config=Config(signature_version="s3v4", s3={"addressing_style": "virtual"}),
    )


def lambda_handler(event, context):
    for record in event["Records"]:
        source = record["s3"]
        key = unquote_plus(source["object"]["key"])
        if not key.lower().endswith((".jpg", ".jpeg", ".png")):
            continue
        obj = s3.get_object(Bucket=source["bucket"]["name"], Key=key)
        output = BytesIO()
        with Image.open(BytesIO(obj["Body"].read()), formats=["JPEG", "PNG"]) as img:
            img.thumbnail((200, 200))
            ImageOps.exif_transpose(img).convert("RGB").save(output, "JPEG")
        target = key + ".thumb.jpg"
        output_s3 = destination_client()
        output_s3.put_object(Bucket=dest, Key=target, Body=output.getvalue(), ContentType="image/jpeg")
        url = output_s3.generate_presigned_url("get_object", Params={"Bucket": dest, "Key": target}, ExpiresIn=900)
        sns.publish(TopicArn=topic, Subject="Thumbnail ready - regional v2",
                    Message=f"Download your thumbnail (valid for 15 minutes):\n\n{url}")

# Serverless thumbnails with AWS and Terraform

Upload a JPG or PNG to S3 to generate a private JPEG thumbnail. This demo uses Python 3.12, Pillow and 13 Terraform-managed AWS resources.

```mermaid
flowchart LR
  A[Source S3] -->|ObjectCreated| B[Lambda + Pillow]
  B -->|JPEG up to 200 x 200| C[Private S3]
  B -->|15-minute presigned URL| D[SNS]
  D --> E[Confirmed subscribers]
```

## Three things to watch for

- **Trigger loops.** Only the source bucket triggers Lambda. Writing the thumbnail to a second bucket prevents recursive calls.
- **Region errors.** If S3 returns `AuthorizationQueryParametersError`, check that the signing region and endpoint match the destination bucket. See [destination_client](lambda_function.py).
- **Who gets the link?** SNS emails the confirmed subscribers, not automatically the uploader. Anyone with the link can use it while valid. Use test images only.

## Run the demo

This creates a separate demo in eu-north-1. Existing console resources are not imported.
Use AWS credentials configured locally. Run from this folder:

    terraform init
    terraform validate
    terraform plan -out=demo.tfplan
    terraform apply demo.tfplan

Enter your email at the plan prompt. Confirm the SNS subscription in your inbox.
Upload a small JPG or PNG to the upload_bucket output. Check thumbnail_bucket and open the emailed link.
For example, uploading `cat.jpg` should produce `cat.jpg.thumb.jpg`. If the email is missing, check SNS confirmation and the Lambda logs in CloudWatch.

After editing lambda_function.py, rebuild using zip -j function.zip lambda_function.py before planning.

## Clean up

Empty both demo buckets and run `terraform destroy` with the same email. Check CloudWatch separately for the auto-created log group `/aws/lambda/nti-thumbnail-tf`, which is outside Terraform state.

## Reading the Terraform files

Terraform reads all the .tf files in this folder together. Start with main.tf
and follow an image from the source bucket to Lambda and then to the thumbnails bucket.
Only the source bucket triggers Lambda, so saving a thumbnail won't start another run.

- variables.tf holds your email input and the default AWS region.
- provider.tf selects the region. versions.tf selects the AWS provider version.
- iam.tf defines what Lambda can do on AWS.
- outputs.tf prints the two bucket names after apply.
- moved.tf maps the old bucket addresses to the new ones for existing deployments (Terraform 1.1+).

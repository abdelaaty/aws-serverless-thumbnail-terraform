# Include the AWS account and region to keep bucket names unique.
data "aws_caller_identity" "current" {}

locals {
  name = "nti-thumbnail-tf"
}

# Upload original images here.
resource "aws_s3_bucket" "source" {
  bucket = "${local.name}-source-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}

resource "aws_s3_bucket_public_access_block" "source" {
  bucket                  = aws_s3_bucket.source.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# Lambda saves the smaller images here.
resource "aws_s3_bucket" "thumbnails" {
  bucket = "${local.name}-thumbnails-${data.aws_caller_identity.current.account_id}-${var.aws_region}"
}

resource "aws_s3_bucket_public_access_block" "thumbnails" {
  bucket                  = aws_s3_bucket.thumbnails.id
  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

# SNS sends the thumbnail link by email.
resource "aws_sns_topic" "alerts" {
  name = local.name
}

resource "aws_sns_topic_subscription" "email" {
  topic_arn = aws_sns_topic.alerts.arn
  protocol  = "email"
  endpoint  = trimspace(var.email)
}

# Pillow is the Python library that resizes images.
resource "aws_lambda_layer_version" "pillow" {
  layer_name               = "${local.name}-pillow"
  filename                 = "pillow.zip"
  source_code_hash         = filebase64sha256("pillow.zip")
  compatible_architectures = ["x86_64"]
  compatible_runtimes      = ["python3.12"]
}

resource "aws_lambda_function" "thumbnail" {
  function_name    = local.name
  role             = aws_iam_role.lambda.arn
  runtime          = "python3.12"
  architectures    = ["x86_64"]
  handler          = "lambda_function.lambda_handler"
  filename         = "function.zip"
  source_code_hash = filebase64sha256("function.zip")
  layers           = [aws_lambda_layer_version.pillow.arn]
  memory_size      = 512
  timeout          = 30

  # The Python code reads these two settings.
  environment {
    variables = {
      DEST_BUCKET   = aws_s3_bucket.thumbnails.id
      SNS_TOPIC_ARN = aws_sns_topic.alerts.arn
    }
  }

  depends_on = [aws_iam_role_policy.images, aws_iam_role_policy_attachment.logs]
}

# Allow the upload bucket to call Lambda.
resource "aws_lambda_permission" "s3" {
  action         = "lambda:InvokeFunction"
  function_name  = aws_lambda_function.thumbnail.function_name
  principal      = "s3.amazonaws.com"
  source_arn     = aws_s3_bucket.source.arn
  source_account = data.aws_caller_identity.current.account_id
}

# Run Lambda on new uploads only in the source bucket.
resource "aws_s3_bucket_notification" "upload" {
  bucket = aws_s3_bucket.source.id
  lambda_function {
    lambda_function_arn = aws_lambda_function.thumbnail.arn
    events              = ["s3:ObjectCreated:*"]
  }

  depends_on = [aws_lambda_permission.s3]
}

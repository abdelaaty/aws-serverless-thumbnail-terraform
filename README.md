# Serverless thumbnails
S3 upload -> Python 3.12 Lambda + Pillow -> private S3 thumbnails -> SNS email with a 15-minute link.
This creates a separate demo in eu-north-1. Existing console resources are not imported.
Use AWS credentials configured locally. Run from this folder:

    terraform init
    terraform validate
    terraform plan -out=demo.tfplan
    terraform apply demo.tfplan

Enter your email at the plan prompt. Confirm the SNS subscription in your inbox.
Upload a small JPG or PNG to the upload_bucket output. Check thumbnail_bucket and open the emailed link.
All confirmed topic subscribers receive every link. Use test images only.
After editing lambda_function.py, rebuild using zip -j function.zip lambda_function.py before planning.
To clean up, empty both demo buckets and run terraform destroy with the same email.

## Reading the Terraform files

Terraform reads all the .tf files in this folder together. Start with main.tf
and follow an image from the source bucket to Lambda and then to the thumbnails bucket.
Only the source bucket triggers Lambda, so saving a thumbnail won't start another run.

- variables.tf holds your email input and the default AWS region.
- provider.tf selects the region. versions.tf selects the AWS provider version.
- iam.tf defines what Lambda can do on AWS.
- outputs.tf prints the two bucket names after apply.
- moved.tf maps the old bucket addresses to the new ones for existing deployments (Terraform 1.1+).

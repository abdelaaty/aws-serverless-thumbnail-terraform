output "upload_bucket" {
  value = aws_s3_bucket.source.id
}

output "thumbnail_bucket" {
  value = aws_s3_bucket.thumbnails.id
}

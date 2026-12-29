# Keep existing buckets when switching from for_each to separate resources.
moved {
  from = aws_s3_bucket.images["source"]
  to   = aws_s3_bucket.source
}

moved {
  from = aws_s3_bucket_public_access_block.private["source"]
  to   = aws_s3_bucket_public_access_block.source
}

moved {
  from = aws_s3_bucket.images["thumbnails"]
  to   = aws_s3_bucket.thumbnails
}

moved {
  from = aws_s3_bucket_public_access_block.private["thumbnails"]
  to   = aws_s3_bucket_public_access_block.thumbnails
}

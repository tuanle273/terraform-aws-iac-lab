terraform {
  required_providers {
    aws = {
      source = "hashicorp/aws"
    }
  }
}

variable "environment" {
  description = "Môi trường triển khai trong bài lab."
  type        = string

  validation {
    condition     = contains(["dev", "prod"], var.environment)
    error_message = "Môi trường phải là dev hoặc prod."
  }
}

resource "aws_s3_bucket" "lab" {
  bucket_prefix = "iac-lab-${var.environment}-"
  force_destroy = false

  tags = {
    Project     = "terraform-aws-iac-lab"
    Environment = var.environment
    ManagedBy   = "Terraform"
  }
}

resource "aws_s3_bucket_public_access_block" "lab" {
  bucket = aws_s3_bucket.lab.id

  block_public_acls       = true
  block_public_policy     = true
  ignore_public_acls      = true
  restrict_public_buckets = true
}

resource "aws_s3_bucket_versioning" "lab" {
  count  = var.environment == "prod" ? 1 : 0
  bucket = aws_s3_bucket.lab.id

  versioning_configuration {
    status = "Enabled"
  }
}

output "bucket_name" {
  description = "Tên bucket S3."
  value       = aws_s3_bucket.lab.id
}

output "versioning_enabled" {
  description = "Terraform có bật versioning cho bucket hay không."
  value       = one(aws_s3_bucket_versioning.lab[*].versioning_configuration[0].status) == "Enabled"
}

output "public_access_blocked" {
  description = "Cả bốn cài đặt chặn truy cập công khai đều được bật."
  value = alltrue([
    aws_s3_bucket_public_access_block.lab.block_public_acls,
    aws_s3_bucket_public_access_block.lab.block_public_policy,
    aws_s3_bucket_public_access_block.lab.ignore_public_acls,
    aws_s3_bucket_public_access_block.lab.restrict_public_buckets,
  ])
}

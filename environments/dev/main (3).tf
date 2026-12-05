terraform {
  required_version = ">= 1.14, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 6.0"
    }
  }
}

variable "aws_region" {
  description = "AWS Region của bucket. Dùng cùng giá trị khi apply và destroy."
  type        = string
  default     = "ap-southeast-1"
}

provider "aws" {
  region = var.aws_region
}

module "storage" {
  source      = "../../modules/storage"
  environment = "prod"
}

output "bucket_name" {
  description = "Tên bucket S3 của prod."
  value       = module.storage.bucket_name
}

output "versioning_enabled" {
  description = "Terraform có bật versioning cho bucket hay không."
  value       = module.storage.versioning_enabled
}

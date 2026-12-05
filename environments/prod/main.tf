terraform {
  required_version = ">= 1.14, < 2.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "6.22.1"
    }
  }
}

variable "aws_region" {
  description = "AWS Region của bucket. Dùng cùng giá trị khi apply và destroy."
  type        = string
  default     = "ap-southeast-1"
}

provider "aws" {
  region                   = var.aws_region
  profile                  = "default"
  custom_ca_bundle         = "${path.root}/../../.emulator/ca.pem"
  shared_credentials_files = ["${path.root}/../../.emulator/emulator_credentials"]
  shared_config_files      = ["${path.root}/../../.emulator/emulator_credentials"]
  skip_metadata_api_check  = true
  allowed_account_ids      = ["000000000000"]
  s3_use_path_style        = true

  endpoints {
    iam = "https://127.0.0.1:9297"
    s3  = "https://127.0.0.1:9297"
    sts = "https://127.0.0.1:9297"
  }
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

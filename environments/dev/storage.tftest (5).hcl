mock_provider "aws" {}

run "plan_prod_bucket" {
  command = plan

  assert {
    condition     = output.versioning_enabled == true
    error_message = "prod phải bật versioning."
  }

  assert {
    condition     = module.storage.public_access_blocked
    error_message = "prod phải bật cả bốn cài đặt chặn truy cập công khai."
  }
}

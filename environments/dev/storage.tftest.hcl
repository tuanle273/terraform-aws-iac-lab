mock_provider "aws" {}

run "plan_dev_bucket" {
  command = plan

  assert {
    condition     = output.versioning_enabled == false
    error_message = "dev phải để tắt versioning."
  }

  assert {
    condition     = module.storage.public_access_blocked
    error_message = "dev phải bật cả bốn cài đặt chặn truy cập công khai."
  }
}

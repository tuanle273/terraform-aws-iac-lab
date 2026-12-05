# Terraform trên AWS · Lab dev và prod

Bài thực hành tiếng Việt về Infrastructure as Code (IaC). Sinh viên dùng Terraform để tạo bucket S3, đọc plan, kiểm tra kết quả trên AWS rồi dọn tài nguyên. Dự trù 30 phút khi công cụ và quyền AWS đã sẵn sàng. Mỗi môi trường chỉ tạo một bucket S3 rỗng, mặc định ở Singapore (`ap-southeast-1`).

| | `dev` | `prod` |
|---|---|---|
| Root module | `environments/dev` | `environments/prod` |
| Tiền tố tên bucket | `iac-lab-dev-` | `iac-lab-prod-` |
| S3 Versioning | Tắt | Bật |
| Chặn truy cập công khai | Bật | Bật |
| Tài nguyên Terraform quản lý | Bucket + cấu hình chặn public | Bucket + cấu hình chặn public + cấu hình versioning |

Hai root cùng gọi `modules/storage`. Mỗi root giữ state local riêng để có thể tạo và xóa độc lập. Tên bucket có hậu tố do provider tạo, nên các nhóm có thể dùng chung AWS account mà vẫn tạo bucket riêng. `prod` là môi trường mô phỏng trong lớp. Với dự án làm chung, có thể chuyển sang [backend S3 có khóa state](https://developer.hashicorp.com/terraform/language/backend/s3) và cấp quyền triển khai riêng cho từng môi trường.

## 1. Chuẩn bị và chạy thử trên máy

Cần [Git](https://git-scm.com/install/) và [Terraform 1.14 trở lên](https://developer.hashicorp.com/terraform/install). Các lệnh Terraform bên dưới chạy từ thư mục repo trên PowerShell, Bash hoặc zsh.

```sh
git clone https://github.com/tuanle273/terraform-aws-iac-lab.git
cd terraform-aws-iac-lab

terraform fmt -check -recursive
terraform -chdir=environments/dev init -lockfile=readonly
terraform -chdir=environments/dev validate
terraform -chdir=environments/dev test

terraform -chdir=environments/prod init -lockfile=readonly
terraform -chdir=environments/prod validate
terraform -chdir=environments/prod test
```

Khi nhận bài lab dưới dạng ZIP, giải nén rồi mở terminal tại thư mục có file README. Tiếp tục từ lệnh `terraform fmt`.

`init` tải AWS provider, nên lần đầu cần Internet và có thể mất vài phút. `test` dùng AWS provider giả lập để kiểm tra cấu hình versioning và chặn public của từng môi trường. GitHub Actions cũng chạy các kiểm tra này, không cần AWS credentials.

## 2. Kết nối AWS

Cài [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html) và dùng AWS sandbox được cấp cho buổi học. Role cần quyền tạo, đọc, gắn tag và xóa bucket S3, quản lý cấu hình Block Public Access và bật versioning. Bài tập tải tệp cần thêm quyền đọc, ghi và xóa object.

Nếu lớp dùng IAM Identity Center, dùng profile giảng viên cung cấp. Nếu chưa có profile, cấu hình theo [hướng dẫn AWS CLI cho IAM Identity Center](https://docs.aws.amazon.com/cli/latest/userguide/cli-configure-sso.html). Ví dụ dưới đây dùng profile `lab`; đổi thành tên profile được cấp.

```powershell
# PowerShell
aws sso login --profile lab
$env:AWS_PROFILE = "lab"
aws sts get-caller-identity
```

```bash
# Bash / zsh
aws sso login --profile lab
export AWS_PROFILE=lab
aws sts get-caller-identity
```

Nếu sandbox cung cấp thông tin đăng nhập tạm thời qua biến môi trường, dùng terminal đã nạp chúng và chạy `aws sts get-caller-identity`. Kiểm tra `Account` và `Arn` trước khi apply. Terraform đọc thông tin đăng nhập từ cùng terminal. Giữ state trên máy để cuối buổi còn dọn được tài nguyên.

## 3. Triển khai dev

```sh
terraform -chdir=environments/dev plan -out=lab.tfplan
terraform -chdir=environments/dev apply lab.tfplan
terraform -chdir=environments/dev output
terraform -chdir=environments/dev state list
terraform -chdir=environments/dev plan
```

Đọc plan trước khi apply. Lần đầu, `dev` dự kiến báo `2 to add`. Sau khi apply, ghi lại tên bucket từ `output`. Plan lần hai dự kiến báo `No changes` vì hạ tầng đã khớp với cấu hình.

## 4. Đối chiếu với prod

```sh
terraform -chdir=environments/prod plan -out=lab.tfplan
```

Tìm `aws_s3_bucket_versioning.lab[0]` trong plan. `prod` dự kiến báo `3 to add`. Có thể dừng ở đây để cả lớp chỉ tạo tài nguyên `dev`. Nếu triển khai cả hai để trình chiếu, chạy tiếp hai lệnh sau.

```sh
terraform -chdir=environments/prod apply lab.tfplan
terraform -chdir=environments/prod output
```

Trong S3 Console, mở bucket bằng tên Terraform in ra. Xem **Block public access** trong **Permissions** và **Bucket Versioning** trong **Properties**. Đối chiếu hai file `terraform.tfstate` trong hai root sau khi đã apply cả hai.

## 5. Dọn tài nguyên

Trong cùng AWS account và terminal đã dùng để apply, chạy `destroy` ở từng môi trường đã tạo. Xem danh sách trước khi xác nhận bằng `yes`.

```sh
terraform -chdir=environments/prod destroy
terraform -chdir=environments/dev destroy
```

Quay lại trang **Buckets** trên S3 Console để xác nhận các bucket của bài lab đã biến mất. Nếu có upload dữ liệu thử, chỉ làm trống bucket do mình vừa tạo. Trong S3 Console, chọn bucket rồi chọn **Empty** để dọn cả phiên bản và delete marker nếu có, sau đó chạy lại `destroy`. Bài lab dùng `force_destroy = false` để dữ liệu tự tải lên không bị Terraform xóa tự động. [Hướng dẫn làm trống bucket S3](https://docs.aws.amazon.com/AmazonS3/latest/userguide/empty-bucket.html)

AWS có thể tính phí request, lưu trữ và truyền dữ liệu theo khu vực. Nếu làm bài tập, chỉ dùng tệp văn bản nhỏ và dọn ngay sau buổi học. [Bảng giá Amazon S3](https://aws.amazon.com/s3/pricing/)

## Kịch bản trình chiếu và bài tập

1. **5 phút** · Mở hai root và module chung. Chỉ ra region, biến `environment`, `count` của versioning và vị trí state.
2. **10 phút** · Chạy plan, apply và plan lần hai ở `dev`. Giải thích vì sao hai lần plan cho kết quả khác nhau.
3. **10 phút** · Đọc plan `prod`. Nếu có thời gian, tạo bucket `prod` và kiểm tra trực tiếp trên S3 Console.
4. **5 phút** · Destroy rồi kiểm tra trên S3 Console. Hỏi sinh viên vì sao chạy destroy ở một root chỉ tác động đến tài nguyên của root đó.

**Bài tập tại lớp** · Thêm tag `Class = "iac-demo"` vào bucket trong module chung. Chạy plan ở `dev` đã apply, xác định ký hiệu `~` và dự đoán kết quả sau apply. Chạy plan ở `prod` để quan sát module dùng chung. Nếu apply bài tập, hãy tạo lại file plan sau khi sửa code.

**Bài tập thêm** · Tải một tệp nhỏ lên bucket `prod`, sửa nội dung và tải lại cùng tên. Bật **Show versions** trong S3 Console để xem các phiên bản. AWS khuyến nghị chờ 15 phút sau lần đầu bật versioning trước khi ghi object, nên phần này phù hợp làm ngoài phần demo ngắn. [Hướng dẫn S3 Versioning](https://docs.aws.amazon.com/AmazonS3/latest/userguide/versioning-workflows.html)

## Lỗi thường gặp

| Triệu chứng | Cách kiểm tra |
|---|---|
| `No valid credential sources found` hoặc phiên đăng nhập hết hạn | Kiểm tra `AWS_PROFILE`, làm mới phiên đăng nhập và chạy lại `aws sts get-caller-identity`. |
| `AccessDenied` | Kiểm tra account, role và quyền S3 trên sandbox. Hỏi giảng viên nếu sandbox chặn thao tác. |
| `BucketNotEmpty` khi destroy | Làm trống đúng bucket của bài lab, gồm phiên bản và delete marker nếu có, rồi chạy lại destroy. |
| Plan bị cũ hoặc vừa đổi cấu hình | Tạo lại plan bằng `terraform plan -out=lab.tfplan` trong đúng root trước khi apply. |
| Sandbox không hỗ trợ Singapore | Đặt `TF_VAR_aws_region` sang region được cấp trước khi plan, giữ nguyên region đến hết lúc destroy. |

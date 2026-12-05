# Terraform + AWS Emulator · Lab dev và prod

Bài thực hành IaC khoảng 30 phút. Sinh viên dùng Terraform để tạo bucket S3 trên **AWS Emulator chính thức**, đọc plan, so sánh hai môi trường và dọn tài nguyên. AWS Emulator chạy bằng Docker ngay trên máy, nên cả lớp có thể thực hành mà không cần tài khoản AWS. [Tài liệu AWS Emulator](https://docs.aws.amazon.com/emulator/)

| | `dev` | `prod` |
|---|---|---|
| Root module | `environments/dev` | `environments/prod` |
| Tiền tố tên bucket | `iac-lab-dev-` | `iac-lab-prod-` |
| S3 Versioning | Tắt | Bật |
| Cấu hình chặn truy cập công khai | Bật | Bật |
| Tài nguyên trong plan đầu tiên | 2 | 3 |

Hai root gọi chung `modules/storage` và giữ hai Terraform state local. Terraform gửi request S3 tới `https://127.0.0.1:9297`. Cả hai môi trường nằm trong cùng một AWS Emulator, với các bucket riêng.

## 1. Chuẩn bị

Cài [Git](https://git-scm.com/install/), [Terraform 1.14 trở lên](https://developer.hashicorp.com/terraform/install) và [Docker có Compose v2](https://docs.docker.com/compose/install/). Dùng Linux containers nếu chạy Docker Desktop trên Windows. Lần đầu cần Internet để tải base image, AWS Emulator và Terraform AWS provider. Nên thực hiện bước này trước giờ demo.

```sh
git clone https://github.com/tuanle273/terraform-aws-iac-lab.git
cd terraform-aws-iac-lab
```

Nếu dùng ZIP, giải nén rồi mở terminal tại thư mục có README. Chạy các lệnh còn lại từ thư mục đó. Các lệnh chính dùng được trong PowerShell, Bash và zsh.

## 2. Khởi động AWS Emulator

```sh
docker compose up --build --wait
docker compose cp emulator:/home/emulator/.aws/emulator/9297/. .emulator
```

Compose đợi endpoint sẵn sàng trước khi trả về. Lệnh thứ hai lấy chứng chỉ HTTPS và credentials tạm của lần chạy hiện tại vào `.emulator/`, thư mục đã được Git bỏ qua. Terraform dùng chúng để kết nối và xác minh ID tài khoản giả lập. Sau khi restart hoặc tạo lại container, chạy lại lệnh `docker compose cp`. [Cách AWS Emulator cấp credentials và chứng chỉ](https://docs.aws.amazon.com/emulator/latest/userguide/cli-reference.html)

## 3. Triển khai dev

```sh
terraform -chdir=environments/dev init -lockfile=readonly
terraform -chdir=environments/dev plan "-out=lab.tfplan"
terraform -chdir=environments/dev apply lab.tfplan
terraform -chdir=environments/dev output
terraform -chdir=environments/dev state list
terraform -chdir=environments/dev plan
```

Trước khi apply, đọc các dòng có dấu `+`. Plan đầu tiên dự kiến báo `2 to add`. Sau apply, ghi lại tên bucket và giá trị `versioning_enabled = false`. Plan lần hai dự kiến báo `No changes`.

## 4. So sánh và triển khai prod

```sh
terraform -chdir=environments/prod init -lockfile=readonly
terraform -chdir=environments/prod plan "-out=lab.tfplan"
terraform -chdir=environments/prod apply lab.tfplan
terraform -chdir=environments/prod output
terraform -chdir=environments/prod state list
```

Tìm `aws_s3_bucket_versioning.lab[0]` trong plan. `prod` dự kiến báo `3 to add` và sau apply in `versioning_enabled = true`. So sánh tên bucket và danh sách tài nguyên trong hai state.

### Kiểm tra qua API bằng AWS CLI (tùy chọn)

Nếu đã cài [AWS CLI v2](https://docs.aws.amazon.com/cli/latest/userguide/getting-started-install.html), dùng terminal riêng. Cấu hình sau trỏ AWS CLI vào file của lab.

```powershell
# PowerShell
$env:AWS_CONFIG_FILE = ".emulator/emulator_credentials"
$env:AWS_SHARED_CREDENTIALS_FILE = ".emulator/emulator_credentials"
```

```bash
# Bash / zsh
export AWS_CONFIG_FILE=.emulator/emulator_credentials
export AWS_SHARED_CREDENTIALS_FILE=.emulator/emulator_credentials
```

```sh
aws --profile default --region ap-southeast-1 --endpoint-url https://127.0.0.1:9297 --ca-bundle .emulator/ca.pem sts get-caller-identity
aws --profile default --region ap-southeast-1 --endpoint-url https://127.0.0.1:9297 --ca-bundle .emulator/ca.pem s3 ls
```

STS phải trả về account `000000000000`. Lệnh S3 liệt kê hai bucket của bài lab nếu cả hai đã được apply.

## 5. Dọn tài nguyên

Khi emulator còn chạy, dùng `destroy` ở từng môi trường đã apply và xác nhận bằng `yes`. Sau đó dừng Docker Compose.

```sh
terraform -chdir=environments/prod destroy
terraform -chdir=environments/dev destroy
docker compose down
```

AWS Emulator giữ tài nguyên trong RAM. Nếu đã dừng hoặc restart container trong lúc làm bài, tài nguyên cũ mất nhưng state local vẫn còn. Khởi động lại emulator, copy lại credentials và chạy `plan`. Với state cùng bài lab, Terraform sẽ nhận ra bucket cũ đã biến mất và đề xuất tạo lại. [Vòng đời của AWS Emulator](https://docs.aws.amazon.com/emulator/latest/userguide/cli-reference.html)

## Kịch bản trình chiếu và bài tập

1. **5 phút** · Mở hai root và module chung. Chỉ ra endpoint local, biến `environment`, `count` của versioning và vị trí hai state.
2. **10 phút** · Chạy plan, apply, rồi chạy plan lần hai ở `dev`. Giải thích vì sao kết quả plan khác nhau.
3. **10 phút** · Chạy `prod`. So sánh hai state và liệt kê bucket qua AWS CLI nếu đã cài.
4. **5 phút** · Destroy `dev` trước, đọc `terraform -chdir=environments/prod state list` và, nếu dùng AWS CLI, liệt kê bucket để xác nhận `prod` vẫn tồn tại. Sau đó destroy `prod` và dừng container.

**Bài tập** · Khi cả hai môi trường đang chạy, thêm tag `Class = "iac-demo"` vào bucket trong module chung. Chạy plan ở mỗi root để tìm ký hiệu `~`. Apply riêng `dev`, rồi chạy lại hai plan để kiểm chứng thời điểm từng môi trường nhận thay đổi.

## Kiểm tra tự động và lỗi thường gặp

`terraform fmt -check -recursive`, `validate` và `terraform test` vẫn có thể chạy sau khi `init`, kể cả khi Docker tắt. Hai test dùng provider giả lập của Terraform để kiểm tra logic module. Chạy `apply` khi Docker bật để kiểm tra các request thực sự đi qua AWS Emulator. [Terraform provider mocking](https://developer.hashicorp.com/terraform/language/tests/mocking)

Bài lab khóa AWS provider ở `6.22.1` để dùng API gắn tag S3 mà emulator hỗ trợ. Nếu đã clone bản cũ, chạy `terraform -chdir=environments/dev init -upgrade` và lặp lại với `prod` để đổi provider. [Giới hạn S3 Control của AWS Emulator](https://github.com/aws/aws-emulator/issues/56)

| Triệu chứng | Cách xử lý |
|---|---|
| Cổng `9297` đang được dùng | Dừng phiên AWS Emulator cũ hoặc container khác đang giữ cổng trước khi chạy Compose. |
| `connection refused` | Chạy `docker compose ps` và `docker compose logs emulator` để kiểm tra trạng thái. |
| Lỗi credentials hoặc chứng chỉ | Kiểm tra container đã sẵn sàng, rồi chạy lại `docker compose cp` để lấy thông tin của lần chạy hiện tại. Nếu terminal đã nạp credentials AWS khác, mở terminal sạch. |
| Plan cũ sau khi sửa code hoặc restart | Tạo lại plan ở đúng root trước khi apply. |

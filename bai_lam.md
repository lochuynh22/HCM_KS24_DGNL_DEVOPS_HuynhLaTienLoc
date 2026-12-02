# Bài làm DevOps – ShopLite

Họ tên:
Mã sinh viên:
Lớp:
Repository: https://github.com/lochuynh22/HCM_KS24_DGNL_DEVOPS_HuynhLaTienLoc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [ ] 4.1.1 Git  - [ ] 4.1.2 Nginx  - [ ] 4.1.3 PostgreSQL
- [ ] 4.2.1 Dockerfile  - [ ] 4.2.2 docker-compose  - [ ] 4.2.3 CI

## Pha 2 (được dùng AI)


### Báo cáo sự cố hệ thống junior/

Tên dịch vụ trong repo là `db` (PostgreSQL), `app` (API) và `proxy` (Nginx).

| # | Hiện tượng và nơi kiểm tra | Nguyên nhân | Cách sửa | Lệnh kiểm chứng |
|---|---|---|---|---|
| 1 | Compose không có Dockerfile để build `app`. | Build context trỏ tới `../app`, nơi chưa có Dockerfile. | Thêm Dockerfile hai giai đoạn. Gradle và JDK 17 build JAR, image chạy dùng JRE 17. | `docker compose -f junior/docker-compose.yml build app` |
| 2 | Cấu hình cũ có thể khiến PostgreSQL thiếu mật khẩu hoặc API dùng sai mật khẩu. | Tệp mẫu khai báo `DB_PASSWORD`. PostgreSQL lại nhận giá trị từ `DB_PASS`. | Cả hai service đọc `junior/.env`. Khi chạy, service `db` chuyển `DB_PASSWORD` thành `POSTGRES_PASSWORD` trước khi gọi entrypoint chính thức. | `docker compose -f junior/docker-compose.yml config --quiet` và `curl -fsS http://localhost:8090/actuator/health` |
| 3 | API có thể lỗi kết nối PostgreSQL khi khởi động lần đầu. | `localhost` trỏ về container API. `depends_on` dạng ngắn chỉ đợi container được khởi động. | Dùng host `db`. Healthcheck DB chạy `SELECT 1` qua TCP. API đợi `db` healthy và tự kiểm tra Actuator. | `docker compose -f junior/docker-compose.yml up -d --build --wait` trên volume mới, rồi `docker compose -f junior/docker-compose.yml ps` |
| 4 | Compose khai báo trùng cổng host `8080`. Proxy trỏ tới cổng API `8081`. | Cả `app` lẫn `proxy` publish cùng một cổng. Spring Boot nghe nội bộ trên `8080`. | Chỉ `proxy` publish `8090:80` và chuyển tiếp tới `app:8080`. Nginx đợi API healthy. | `docker compose -f junior/docker-compose.yml ps` và `curl -fsS http://localhost:8090/api/products` |

Kiểm tra local ngày 02/12/2026 sau khi sao chép tệp mẫu sang `junior/.env`:

```bash
cp junior/.env.example junior/.env
docker compose -f junior/docker-compose.yml up -d --build --wait
docker compose -f junior/docker-compose.yml ps
curl -fsS http://localhost:8090/api/products
curl -fsS http://localhost:8090/actuator/health
```

Đã kiểm tra trên volume mới. `db` healthy trước khi `app` bắt đầu. Cả hai healthy sau lần chạy đầu và cả ba container có số lần restart bằng 0. `/api/products` trả HTTP 200. Actuator trả `UP`, thành phần `db` trả `UP` và nhận diện PostgreSQL. Chạy Compose lần thứ hai dùng lại cả ba container. Chỉ gateway publish cổng host, mọi service dùng `unless-stopped` và API có giới hạn 512 MiB.

### Pipeline phát hành (release.yml): lỗi đã sửa

| # | Hiện tượng và nơi kiểm tra | Nguyên nhân | Cách sửa | Lệnh kiểm chứng |
|---|---|---|---|---|
| 1 | Push `deploy-1` không khớp trigger. | Workflow lắng nghe `release-*`. | Đổi thành `deploy-*` và kiểm tra commit của tag thuộc `main`. | `git merge-base --is-ancestor deploy-1 main` và xem workflow Release image trong tab Actions. |
| 2 | Bước test trỏ sai chỗ và chọn sai phiên bản Java. | Wrapper nằm trong `app/` và dự án dùng Java 17. Workflow chạy từ thư mục gốc với Java 11. | Dùng Temurin 17 và chạy Gradle trong `app/`. Lỗi test làm dừng các bước phát hành. | Trong `app/`, chạy `./gradlew --no-daemon test`, rồi xem bước Test trong Actions. |
| 3 | Bước login và build trỏ sai thông tin phát hành. | Workflow dùng secret tự đặt, context gốc và tên image `shoplite`. | Dùng `GITHUB_TOKEN` có `packages: write`, build từ `./app` và đẩy `ghcr.io/<owner viết thường>/shoplite-api:<tag>` cùng `:latest`. | Xem bước Build and push trong Actions, sau đó chạy `docker pull ghcr.io/lochuynh22/shoplite-api:deploy-1` và kiểm tra tag `latest` trong Packages. |
| 4 | `/api/version` của image chưa mang tên tag phát hành. | Bước build không truyền giá trị cho `APP_VERSION`. | Truyền `github.ref_name` vào Docker build và lưu giá trị trong biến runtime của image. | Chạy image với profile `local`, rồi gọi `curl -fsS http://localhost:8080/api/version`. |

Gradle local đạt 3/3 bài test và `actionlint` chạy thành công. Image build local với `APP_VERSION=deploy-1` khởi động được bằng H2 ở profile `local`. Health trả `UP`, và `/api/version` trả `{"version":"deploy-1"}`.

Sau khi GitHub Actions phát hành, kiểm tra visibility ở Packages → shoplite-api → Package settings. Dùng các lệnh sau để xác minh image công khai khi cổng 8080 trên máy đang trống:

```bash
docker pull ghcr.io/lochuynh22/shoplite-api:deploy-1
docker run --rm -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 ghcr.io/lochuynh22/shoplite-api:deploy-1
```

Từ terminal khác, gọi `curl -fsS http://localhost:8080/api/version`.

### Nhật ký dùng AI

| # | Nội dung hỏi AI | AI gợi ý | Kết quả áp dụng và lý do |
|---|---|---|---|
| 1 | Chẩn đoán vì sao Compose Junior không chạy. | Đối chiếu build context, biến môi trường, tên service và cổng của Spring Boot. | Dùng Dockerfile chung và giữ nguyên `db`, `app`, `proxy` theo repo. Chỉ mở cổng gateway theo phần nâng cao. |
| 2 | Làm sao để API đợi PostgreSQL thật sự sẵn sàng trên volume mới. | Dùng điều kiện `service_healthy` và kiểm tra DB qua TCP. | Dùng truy vấn SQL xác thực thay cho chỉ kiểm tra tiến trình. API tự kiểm tra Actuator để bao gồm trạng thái DB. |
| 3 | Sửa workflow GHCR và làm `/api/version` khớp tag. | Chạy test bằng Java 17 trước khi phát hành, dùng token của workflow và truyền tag qua build arg. | Dùng cơ chế `APP_VERSION` đã có trong Spring Boot, tránh sửa Java. Kiểm chứng workflow bằng actionlint và chạy thử image H2 tại chỗ. |

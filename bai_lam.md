# Bài làm DevOps – ShopLite

Họ tên: (điền họ tên của bạn)
Mã sinh viên: (điền mã sinh viên)
Lớp: (điền lớp)
Repository: https://github.com/VONGUYENQUOCDAT/HCM-KS24-CNTT1_DevOps_DanhGiaNangLuc

## Pha 1 (không dùng AI) – tự đánh dấu phần đã push trước mốc 1

- [x] 4.1.1 Git  - [x] 4.1.2 Nginx  - [x] 4.1.3 PostgreSQL
- [x] 4.2.1 Dockerfile  - [x] 4.2.2 docker-compose  - [x] 4.2.3 CI

## Pha 2 (được dùng AI)

### Báo cáo sự cố hệ thống junior/

| # | Hiện tượng (lỗi gì, xem ở đâu) | Nguyên nhân | Cách sửa | Kiểm chứng bằng lệnh nào |
|---|---|---|---|---|
| 1 | `docker compose -f junior/docker-compose.yml up -d --build` báo lỗi không tìm thấy context build `./app` | Trong `junior/docker-compose.yml`, dịch vụ `api` khai báo `build: ./app` (tính từ thư mục `junior/`), trong khi mã nguồn nằm ở `../app` | Đổi `build: ./app` thành `build: ../app` | `docker compose -f junior/docker-compose.yml build` |
| 2 | `api` không kết nối được PostgreSQL (`Connection refused` trong `docker compose logs api`) | Biến môi trường `DB_PORT` đặt sai là `"5433"`, trong khi PostgreSQL bên trong container lắng nghe cổng mặc định `5432` | Đổi `DB_PORT: "5433"` thành `DB_PORT: "5432"` | `docker compose -f junior/docker-compose.yml logs api` |
| 3 | `api` báo `UnknownHostException: postgres` trong log container `api` | `postgres` chỉ gắn vào network `data`, còn `api` chỉ gắn vào network `backend` nên hai container không nhìn thấy nhau qua DNS nội bộ | Gắn `api` vào cả hai network `data` và `backend` (giữ `gateway` chỉ ở `backend`) | `docker compose -f junior/docker-compose.yml ps` và `curl -i http://localhost:8090/actuator/health` |
| 4 | `api` khởi động trước khi `postgres` sẵn sàng trên volume trống dẫn tới lỗi kết nối và phải restart; chưa có trạng thái `healthy` | Thiếu `healthcheck` cho `postgres` và `api`; `depends_on` của `api` chỉ chờ container chạy chứ chưa chờ `condition: service_healthy` | Thêm `healthcheck` (`pg_isready` cho `postgres`, `curl -sf http://localhost:8080/actuator/health` cho `api`), dùng `depends_on` với `condition: service_healthy`; bổ sung `restart: unless-stopped` cho 3 dịch vụ và `mem_limit: 512m` cho `api` | `docker compose -f junior/docker-compose.yml down -v && docker compose -f junior/docker-compose.yml up -d --build` rồi `docker compose -f junior/docker-compose.yml ps` và `docker inspect shoplite-csv-api-1 --format '{{.RestartCount}} {{.HostConfig.Memory}}'` |
| 5 | Gọi `http://localhost:8090/api/products` báo `Empty reply` / `Connection reset` | `gateway` ánh xạ cổng `"8090:8080"`, trong khi cấu hình `junior/nginx/default.conf` lắng nghe `listen 80;` | Sửa cổng của `gateway` thành `"8090:80"` (và chỉ `gateway` mở cổng ra máy host) | `curl -i http://localhost:8090/api/products` và `curl -s http://localhost:8090/actuator/health` |

### Pipeline phát hành (release.yml): lỗi đã sửa

1. **Sai tên runner (`ubuntu-lastest`)**:
   - *Hiện tượng*: GitHub Actions không tìm thấy runner, job bị treo/lỗi khi khởi chạy (xem tab Actions).
   - *Nguyên nhân*: Gõ sai chính tả `ubuntu-lastest`.
   - *Cách sửa*: Sửa thành `runs-on: ubuntu-latest`.
2. **Thiếu quyền đẩy package lên GHCR (`403 Forbidden` / `permission_denied`)**:
   - *Hiện tượng*: Bước `Build and push` báo lỗi không có quyền ghi lên `ghcr.io` trong log Actions.
   - *Nguyên nhân*: Workflow không khai báo `permissions` nên `GITHUB_TOKEN` thiếu quyền `packages: write`.
   - *Cách sửa*: Thêm `permissions: contents: read` và `packages: write`.
3. **Chạy `./gradlew test` sai thư mục làm việc**:
   - *Hiện tượng*: Bước `Test` báo `./gradlew: No such file or directory` trong log Actions.
   - *Nguyên nhân*: `gradlew` nằm trong thư mục `app/`, không phải thư mục gốc repository.
   - *Cách sửa*: Tách job `test` riêng với `defaults.run.working-directory: app`, cache Gradle bằng `gradle/actions/setup-gradle@v4`, cấp quyền `chmod +x gradlew` và chạy `./gradlew test --no-daemon`; job `image` khai báo `needs: test` để chỉ đẩy image khi test xanh.
4. **Sai địa chỉ registry (`ghcr.com`)**:
   - *Hiện tượng*: Bước `Login GHCR` lỗi đăng nhập/không kết nối được registry.
   - *Nguyên nhân*: Ghi nhầm `registry: ghcr.com` thay vì `ghcr.io`.
   - *Cách sửa*: Sửa thành `registry: ghcr.io`.
5. **Sai đường dẫn Dockerfile (`file: Dockerfile`)**:
   - *Hiện tượng*: Bước `Build and push` báo không tìm thấy `Dockerfile`.
   - *Nguyên nhân*: Tham số `file` của `docker/build-push-action@v6` tính tương đối từ gốc repository, còn Dockerfile nằm tại `./app/Dockerfile`.
   - *Cách sửa*: Sửa thành `file: ./app/Dockerfile`.
6. **Tên chủ sở hữu chứa chữ in hoa & tiêu chí nâng cao (tag `latest`, `APP_VERSION`)**:
   - *Hiện tượng*: `docker/build-push-action` báo lỗi `invalid reference format: repository name must be lowercase` do `github.repository_owner` (`VONGUYENQUOCDAT`) có chữ hoa.
   - *Cách sửa*: Thêm bước chuyển `github.repository_owner` sang chữ thường (`tr '[:upper:]' '[:lower:]'`), đẩy đồng thời 2 tag `${{ github.ref_name }}` và `latest`, và truyền `build-args: APP_VERSION=${{ github.ref_name }}` để `GET /api/version` trả đúng tên tag.
   - *Kiểm chứng*: Đẩy tag `deploy-1` (`git tag deploy-1 && git push origin deploy-1`), kiểm tra workflow xanh trên tab Actions, chuyển package sang Public và chạy `docker run --rm -e SPRING_PROFILES_ACTIVE=local -p 8080:8080 ghcr.io/vonguyenquocdat/shoplite-api:deploy-1` rồi gọi `curl http://localhost:8080/api/version`.

### Nhật ký dùng AI

| # | Bạn hỏi AI điều gì | AI gợi ý gì | Bạn giữ / sửa / bỏ, vì sao |
|---|---|---|---|
| 1 | Rà soát dự án và đối chiếu các phần còn thiếu/lỗi của Pha 1 theo đề bài trước khi sang Pha 2 | Phát hiện `.gitignore` viết thiếu chữ `s` (`secret.properties`), `intern/run_db.sh` sai thông tin DB (`postgres`/`csv` thay vì `baocao`/`csv2026`), chưa có `.github/workflows/ci.yml` và chưa commit `docker-compose.yml` + `.env.example` | **Giữ** toàn bộ và tự kiểm chứng bằng `docker compose up/down`, chạy lại 2 lần các script `intern/` và push lên `main` |
| 2 | Chẩn đoán và sửa toàn bộ lỗi khiến `junior/docker-compose.yml` không khởi động được, kèm thêm healthcheck, giới hạn RAM và chính sách restart | Chỉ ra 5 lỗi (`build: ./app`, `DB_PORT: 5433`, tách network `data`/`backend`, cổng gateway `8090:8080`, thiếu `healthcheck` & `condition: service_healthy`), đề xuất thêm `restart: unless-stopped` và `mem_limit: 512m` cho `api` | **Giữ** và kiểm chứng bằng `docker compose -f junior/docker-compose.yml down -v && up -d --build`, kiểm tra `RestartCount=0`, `api`/`postgres` `healthy`, gọi `/api/products` (200) và `/actuator/health` (`UP`, `db: UP`) |
| 3 | Phân tích lỗi trong `.github/workflows/release.yml` và cấu hình đẩy image lên GHCR kèm tag `latest` và `APP_VERSION` theo tên tag | Chỉ ra 6 lỗi (`ubuntu-lastest`, thiếu `permissions`, sai `working-directory` của `gradlew`, `ghcr.com`, `file: Dockerfile`, chữ hoa ở `repository_owner`), gợi ý tách job `test` và `image` (`needs: test`) + truyền `build-args: APP_VERSION=${{ github.ref_name }}` | **Giữ** cấu trúc 2 job `test` → `image` để đảm bảo chỉ đẩy image khi test xanh, và kiểm chứng thực tế bằng cách push tag `deploy-1` lên GitHub |

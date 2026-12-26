# Deploy Planner Web + Backend trên Coolify

Stack dùng [`../docker-compose.yml`](../docker-compose.yml), build **Flutter Web**
và NestJS từ source. Không build Android.

```text
https://planner.example.com
         │
    Coolify proxy (HTTPS)
         │
    frontend:80 (Nginx + Flutter Web)
         ├── /api/* ──► backend:3000 ──► MongoDB + Redis
         └── /*     ──► static files / SPA
```

Browser gọi `https://planner.example.com/api/v1/...`. Nginx mới gọi
`http://backend:3000/api/v1/...` qua Docker. API truy cập được qua domain chung
để web hoạt động; backend không có domain riêng hoặc cổng host. MongoDB và Redis
chỉ nằm trong network `data` với `internal: true`. Backend có outbound Internet
để gọi Firebase, Cloudflare R2 và GitHub.

## Chạy MongoDB và Redis trên máy phát triển

Từ thư mục Planner, chạy `docker compose -f deploy/compose.local.yml up -d --wait`.
Cấu hình này chỉ bind loopback, dùng volume riêng của project `planner-local`.
Backend chạy trên máy dùng `MONGODB_URI=mongodb://127.0.0.1:27017/planner` và
`REDIS_URL=redis://127.0.0.1:6379`. Dừng bằng `docker compose -f deploy/compose.local.yml stop`.
Không cần RabbitMQ. Coolify dùng các service cùng stack trên server và không kết nối ngược về máy phát triển.

## 1. Chuẩn bị source

Coolify cần một repository/checkout có đủ cấu trúc:

```text
docker-compose.yml
planner-backend/  # Dockerfile, package*.json, src/, scripts/prepare-database.mjs
planner-frontend/ # Dockerfile, nginx.conf, .dockerignore, pubspec.*, lib/, web/, assets/, config/*.example.json
```

Các context `./planner-backend` và `./planner-frontend` phải có trong checkout.
Chỉ chọn riêng repo backend sẽ không có source frontend. Nếu quản lý hai repo
riêng, chuẩn bị checkout chung có cả hai trước khi chạy Compose, hoặc đưa source
vào một repo triển khai chung. Workspace hiện tại chưa có Git metadata.

Dùng resource **Application → Git → Docker Compose**. Không chỉ dán YAML vào
**Docker Compose Empty**: resource đó không có Git checkout để cung cấp hai build
context. Để dùng cách dán YAML, cần build/push hai image lên registry trước rồi
thay `build:` bằng `image:` tương ứng.

Frontend builder dùng archive chính thức Flutter **3.50.1 / Dart 3.14.0**, kiểm tra
SHA-256 trước khi giải nén. Builder là `linux/amd64`; server x64 chạy trực tiếp,
server ARM cần hỗ trợ emulation x64. Backend dùng Node **22.19.0**.

## 2. Credential trên server

Tạo thư mục ngoài source trên **server chạy Docker**, ví dụ:

```text
/data/planner/secrets/
  firebase-service-account.json
  github-app.private-key.pem
```

Đưa hai credential thật vào đây qua kênh quản trị server, đặt
`PLANNER_SECRETS_DIR=/data/planner/secrets`. Compose mount read-only vào backend
ở `/run/secrets`; frontend và build không nhận các file này. Thư mục phải tồn tại;
Compose không tự tạo khi gõ sai đường dẫn.

Backend chạy bằng user `node` (UID/GID `1000:1000`). Trên Linux, dùng quyền thư mục
`750`, file `640`, owner `root:1000` hoặc ACL tương đương để container đọc được.

## 3. Cấu hình Coolify

1. Tạo Application từ repo chứa toàn bộ source, chọn build pack **Docker Compose**.
2. Đặt **Base Directory** `/`, **Docker Compose Location** `/docker-compose.yml`.
3. Nhập biến theo [`compose.env.example`](compose.env.example) trong **Environment
   Variables**, thay các placeholder bằng giá trị thật. Không commit credential.
4. Đặt `PUBLIC_APP_URL=https://planner.example.com`: HTTPS origin, không path,
   không `/` cuối, không thêm `:80`. Giá trị này cũng là `CORS_ORIGINS` backend.
5. Các biến public `PUBLIC_APP_URL`, `FIREBASE_API_KEY`, `FIREBASE_APP_ID`,
   `FIREBASE_PROJECT_ID`, `FIREBASE_MESSAGING_SENDER_ID`, `FIREBASE_AUTH_DOMAIN`,
   `FIREBASE_STORAGE_BUCKET` phải có lúc **build**. Các biến backend phải có lúc
   **runtime**; `FIREBASE_PROJECT_ID` dùng cả hai. Không đánh dấu credential R2,
   GitHub hoặc đường dẫn secrets là build variable.
6. Trong **Domains**, chỉ gắn domain cho service **frontend**, port nội bộ **80**.
   Giá trị Coolify có thể là `https://planner.example.com:80` để chỉ định port đích;
   URL người dùng vẫn là `https://planner.example.com`.
7. Không gắn domain hoặc publish host port cho backend, MongoDB, Redis.
   Giữ cách triển khai Compose do Coolify quản lý, không bật raw deployment.
   Không nối backend/DB vào network dùng chung của các resource khác.
8. Trỏ DNS domain về server và **Deploy**.

Đổi domain hoặc public Firebase config cần **rebuild frontend** vì Flutter đóng
gói `--dart-define` vào JavaScript. JSON config local bị loại khỏi build context;
Dockerfile tạo lại asset từ bản example và dùng production defines.
Build này đặt `DEMO_MODE=false`.

## 4. Dịch vụ ngoài Docker

- Bật Google provider và thêm `planner.example.com` vào **Firebase Authentication
  → Settings → Authorized domains**. Web/backend phải dùng cùng Firebase project.
  `FIREBASE_AUTH_DOMAIN` mặc định `<project-id>.firebaseapp.com` dùng được với luồng
  đăng nhập popup hiện tại.
- Bucket R2 cần CORS cho origin `https://planner.example.com`, cho phép
  `PUT`/`GET`/`HEAD` và các signed headers cần thiết. Browser upload/download trực
  tiếp qua presigned URL. Compose không thay thế Firebase hoặc R2.
- Backend cần GitHub App ID, private key và webhook secret thật ngay khi bootstrap,
  dù chưa dùng màn hình tích hợp. Đặt **Setup URL** của GitHub App là
  `https://planner.example.com/integrations/github/callback` (SPA sẽ gọi API cùng
  Firebase token). **Webhook URL** là
  `https://planner.example.com/api/v1/webhooks/github`, content type JSON và cùng
  `GITHUB_WEBHOOK_SECRET` với backend.

## 5. Dữ liệu và kiểm tra

MongoDB chạy standalone. Backend không gọi transaction nhiều document.
Mỗi thay đổi task dùng version và ghi lịch sử chờ đồng bộ trong chính document task.
Backend khôi phục lịch sử chưa đồng bộ lúc khởi động và khi đọc task theo ID.
Các thao tác workspace nhiều bước dùng xử lý tuần tự trong một tiến trình và
hoàn tác một số bước khi có lỗi. Không có đảm bảo rollback khi tiến trình dừng đột ngột.
Dùng một instance backend cho cấu hình này. Nếu chuyển từ volume replica set cũ,
sao lưu và thử khôi phục dữ liệu trên volume standalone riêng trước khi chuyển.

Backend chờ MongoDB và Redis healthy, rồi chạy `prepare-database.mjs` để tạo
collections và indexes theo schema (production đang tắt Mongoose `autoIndex`).
Script chạy lại được, không drop index hoặc dữ liệu. Dữ liệu cũ vi phạm unique
index sẽ khiến deploy fail để người vận hành xử lý. Sau đó NestJS chạy, healthcheck
gọi `/api/v1/health/ready`, frontend chờ backend healthy trước khi khởi động.

Volume `mongodb-data`, `mongodb-config`, `redis-data` giữ dữ liệu qua redeploy.
Database không bật password trong stack này và được cô lập ở network `data`;
không publish port, gắn domain hay nối vào network dùng chung. Sao lưu MongoDB
trước khi nâng phiên bản hoặc đổi storage; không xóa volume khi redeploy.

`TRUST_PROXY_HOPS=2` ứng với Coolify proxy → Nginx → NestJS để throttling đọc đúng
IP người dùng. Nếu đổi topology, chỉnh lại số lớp proxy. Mặc định backend ngoài
stack vẫn là `0` (không tin proxy).

Kiểm tra sau deploy:

```sh
curl --fail https://planner.example.com/healthz
curl --fail https://planner.example.com/api/v1/health/ready
curl -I https://planner.example.com/workspaces
curl -I https://planner.example.com/assets/missing-file.js
```

Kỳ vọng: healthz trả `ok`, API readiness trả JSON có MongoDB/Redis `up`, deep link
SPA trả HTML, asset thiếu trả `404`. Đăng nhập Google, tạo workspace/task và thử
upload để xác nhận integration thật. Lỗi `/api/*` không bị rewrite thành HTML.
Swagger tắt trong production. API dùng `Cache-Control: no-store`, HTML/JS dùng
revalidation để cập nhật bản mới sau deploy.

Chạy ngoài Coolify, từ workspace root:

```sh
docker compose --env-file /absolute/path/to/planner-deploy.env config --quiet
docker compose --env-file /absolute/path/to/planner-deploy.env up -d --build
```

File env riêng lấy cấu trúc từ `compose.env.example`. Stack không map cổng host;
cần reverse proxy cùng Docker network hoặc override chỉ publish frontend khi
chạy local. `PUBLIC_APP_URL` production vẫn phải là HTTPS.

Tham chiếu: [Coolify Docker Compose](https://coolify.io/docs/applications/builds/docker-compose),
[Docker startup order](https://docs.docker.com/compose/how-tos/startup-order/),
[Flutter SDK archive](https://docs.flutter.dev/install/archive).

Kiểm tra thay đổi deploy từ thư mục backend:

```sh
npm run build
npm run test:e2e -- --runInBand
```

Test dùng MongoDB standalone tạm, không dùng database/credential production;
cần tải MongoDB binary ở lần chạy đầu.

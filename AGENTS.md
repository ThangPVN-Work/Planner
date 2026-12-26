# AGENTS.md — Planner Workspace Guide

Workspace `d:\code\Planner` gồm tài liệu thiết kế hệ thống cùng hai mã nguồn **Backend** và **Frontend**:

## 1. Backend (`planner-backend/`)
- **Backend repo**: `planner-backend/` (Git remote `origin`: `https://github.com/Thangwibu1/nest-backend-planner.git`)
- **Agent guide chi tiết của backend**: [planner-backend/AGENTS.md](./planner-backend/AGENTS.md)
- **README của backend**: [planner-backend/README.md](./planner-backend/README.md)
- **Super Guide triển khai Backend từ A–Z**: [docs/backend/PLANNER_BACKEND_SUPER_GUIDE.md](./docs/backend/PLANNER_BACKEND_SUPER_GUIDE.md)

## 2. Frontend (`planner-frontend/`)
- **Frontend app**: `planner-frontend/` (Flutter Web ưu tiên + hỗ trợ Android, triển khai theo [Planner – Figma](https://www.figma.com/design/1t68CVCwEiSqVOYIpgMzce/Planner?node-id=0-1))
- **Agent guide chi tiết của frontend**: [planner-frontend/AGENTS.md](./planner-frontend/AGENTS.md)
- **README của frontend**: [planner-frontend/README.md](./planner-frontend/README.md)
- **Kiến trúc & cấu trúc thư mục Frontend**: [docs/frontend/PLANNER_FLUTTER_WEB_ARCHITECTURE.md](./docs/frontend/PLANNER_FLUTTER_WEB_ARCHITECTURE.md)
- **Super Guide triển khai Frontend từ A–Z**: [docs/frontend/PLANNER_FLUTTER_SUPER_GUIDE.md](./docs/frontend/PLANNER_FLUTTER_SUPER_GUIDE.md)
- **Tài liệu nội bộ của frontend**: [planner-frontend/docs/](./planner-frontend/docs/) (`architecture.md`, `api_contract.md`, `auth_and_environments.md`, `document_and_assets.md`, `testing_and_release.md`)

## 3. Tài liệu Thiết kế Cốt lõi Dùng chung
- **Database & Domain contracts**: [docs/database/README.md](./docs/database/README.md)

---

## Quy tắc Làm việc Chung trong Workspace
- Khi làm việc trong `planner-backend/`, luôn tuân thủ kiến trúc Modular Monolith, ESM `.js` imports, env contract, kiểm tra `npm run lint && npm run build`, bảo vệ secrets và quy tắc commit trong [planner-backend/AGENTS.md](./planner-backend/AGENTS.md).
- Khi làm việc trong `planner-frontend/`, luôn tuân thủ kiến trúc Feature-first MVVM (`presentation → domain ← data`, `domain/` Pure Dart), quy ước SDK Flutter `3.50.1` (`package:material_ui/material_ui.dart`, cấm `dart:io` trong `lib/`), tách biệt `ApiClient` và `UploadClient`, đối chiếu API thực tế trong `planner-frontend/docs/api_contract.md`, và vượt qua đầy đủ `dart format --output=none --set-exit-if-changed lib test`, `flutter analyze`, `flutter test` và `flutter build web --release` theo [planner-frontend/AGENTS.md](./planner-frontend/AGENTS.md).
- Tuyệt đối không đọc/log/commit nội dung `.env`, `secrets/*`, private keys hoặc đưa credential backend vào `planner-frontend/`.

# Hợp đồng DisNoteDocument & Tài nguyên R2

## 1. DisNoteDocument (`schemaVersion = 1`)

- Lưu trực tiếp dưới dạng JSON object (`format: "disnote-document"`, `schemaVersion: 1`, `id`, `blocks`, `metadata`).
- Không stringify hai lần, không chuyển sang Markdown/HTML.
- Khi chỉnh sửa văn bản trên UI, `DisNoteDocumentValue.copyWithUpdatedContent` bảo toàn nguyên vẹn các block mở rộng chưa biết để không làm mất dữ liệu.
- Mention người dùng lưu `{ "type": "mention", "props": { "entityType": "user", "entityId": "<24-hex>", "label": "..." } }`.
- Ảnh trong mô tả lưu `{ "type": "image", "version": 1, "props": { "assetId": "<24-hex>", "alt": "..." } }` — không lưu signed URL vào document.

## 2. Tải ảnh lên Cloudflare R2

1. Tạo task trước (chưa chứa ảnh).
2. Gọi `POST .../assets/upload-intents` qua `ApiClient`.
3. Gửi `PUT` bytes lên signed URL bằng `UploadClient` riêng biệt (**không** gửi header `Authorization` của Firebase).
4. Gọi `POST .../assets/complete` với `uploadToken` (hỗ trợ thử lại bước complete nếu mạng gián đoạn sau khi PUT thành công).
5. Khi hiển thị, `ResolvedTaskAssetImage` xin `download-url` ngắn hạn theo nhu cầu.

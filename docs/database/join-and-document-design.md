# Join code, task scope và DisNoteDocument JSON

Ngày cập nhật: 21/11/2026. Thay thế quyết định Markdown và workspaceId trên task-owned child documents trong bản trước.

## Workspace: hai cách tham gia

```javascript
// Dữ liệu giả; BSON types minh họa dưới dạng mongosh.
{
  _id: ObjectId('000000000000000000000064'),
  name: 'Planner Team',
  taskPrefix: 'PLN',
  joinCode: 'PLN7K9M2QX',
  joinCodeExpiresAt: ISODate('2026-11-26T00:00:00Z'),
  // repositories, counter, version, createdAt, updatedAt...
}
```

- **Nhập mã**: user đã đăng nhập Google nhập mã workspace để tham gia ngay với quyền member.
- **Lời mời email**: vẫn dùng workspace_invitations nếu owner muốn mời đúng địa chỉ email. Mã join không tạo invitation record cho từng lượt dùng.
- joinCode là chuỗi ngẫu nhiên 10 ký tự trong `ABCDEFGHJKLMNPQRSTUVWXYZ23456789`, không suy ra từ taskPrefix/name/workspaceId. Mã seed là giả, không dùng để cấp quyền thật.
- Unique partial index trên joinCode khi field là string; tạo bằng CSPRNG, retry nếu trùng. Mã được lưu trong workspace để owner xem/copy và chia sẻ; response thông thường cho member không trả joinCode.
- joinCodeExpiresAt optional: nếu có thì check còn hạn; nếu không có thì code không tự hết hạn. Tắt join-code bằng `$unset: {joinCode: '', joinCodeExpiresAt: ''}`. Rotate bằng mã mới và hạn mới; mã cũ ngừng hoạt động.
- Chỉ owner được xem/đổi/tắt mã; admin không mặc định là owner. Nhận mã, trim + uppercase rồi kiểm tra pattern; chỉ user active đã xác thực được join, endpoint có rate limit và không log raw code.
- Join idempotent: nếu user đã là member thì trả workspace hiện tại. `$addToSet: {workspace_member: workspaceId}`; tuyệt đối không thêm workspace_owner hoặc đổi role.
- Join/rotate/revoke/leave dùng transaction có write-guard trên workspace.version. Join phải recheck mã/hạn và version tại write, serialize với rotate/revoke, cập nhật membership cùng commit; không chỉ kiểm mã ngoài transaction rồi thêm member sau. Rotate chỉ chặn lượt join sau đó, không tự kick member đã tham gia.
- Liên kết chia sẻ, nếu cần UI sau này, nên đưa code trong URL fragment rồi gửi code qua POST; không cần lưu join URL riêng trong DB.

Gợi ý API: `POST /workspaces/join` nhận `{code}`; `POST /workspaces/:id/join-code/rotate` cho owner; `DELETE /workspaces/:id/join-code` tắt mã. Đây là hợp đồng đề xuất, chưa implement endpoint.

## Task-owned documents không lặp workspaceId

| Document | Tham chiếu | Cách xác định workspace |
|---|---|---|
| tasks | workspaceId | Trực tiếp |
| task_updates | taskId | taskId → tasks.workspaceId |
| task_reviews | taskId + updateId | taskId → tasks.workspaceId; updateId phải thuộc đúng taskId |
| assets | taskId | taskId → tasks.workspaceId |

workspaceId vẫn có ở topics và workspace_invitations vì chúng thuộc workspace trực tiếp, không phải task. Không được bỏ taskId khỏi task_updates.

Ví dụ `GET /tasks/:taskId/updates`: tải task → xác thực users.workspace_member chứa task.workspaceId → query task_updates theo taskId, sort taskVersion. Với endpoint chỉ có updateId, tải update → task cha → membership trước khi trả dữ liệu. Ghi child chỉ sau khi kiểm tra quyền task; không nhận workspaceId tùy ý từ request. Reviewer/evidence/assets phải thuộc cùng task/workspace suy ra từ task cha. Index lịch sử `{taskId:1, taskVersion:1}` đủ cho luồng này; không cần index workspaceId của child.

task_reviews giữ taskId để tra lịch sử review trực tiếp theo task; đó là index/query quyết định có chủ đích, không phải nguồn tenant thứ hai. Lưu taskId và updateId phải được service kiểm tra khớp. Không có duplicate workspaceId cần đồng bộ.

## Description lưu nguyên contract của thư viện

Đã đối chiếu tài liệu/mã nguồn của chính thư viện trong checkout cục bộ:

- `DisNote-Document-Library/docs/FLUTTER.md`, phần đọc/validate/save document.
- `sdks/flutter/lib/src/model.dart`: DisNoteDocument.fromJson / toJson.
- `packages/disnote/src/core/model/document.ts`: canonical envelope, schemaVersion=1.
- `packages/disnote/src/core/validation/index.ts` và image block registry.

URL người dùng cung cấp: https://document.disnote.app/vi/docs/flutter/overview/ . Trang không truy cập được từ phiên này; không coi checkout local là bằng chứng nội dung bản deploy giống hệt. Kết quả kiểm tra actual local validator được ghi riêng trong document-contract-report.json.

```json
{
  "format": "disnote-document",
  "schemaVersion": 1,
  "id": "planner-task-PLN-2-description",
  "blocks": [
    {
      "id": "pln2-body",
      "type": "paragraph",
      "version": 1,
      "props": {},
      "content": [{"type": "text", "text": "Hoàn thiện timeline tiến độ."}]
    }
  ],
  "metadata": {
    "createdAt": "2026-11-15T00:00:00Z",
    "updatedAt": "2026-11-19T03:00:00Z",
    "locale": "vi"
  }
}
```

Object trên nằm trực tiếp trong `tasks.description` (BSON object). Không jsonEncode thành string khi lưu MongoDB, không lưu HTML/Markdown và không tự đổi schema blocks của thư viện. JSON serialization chỉ dùng ở lớp truyền tải HTTP. ID block/document của thư viện là string, không ép thành Mongo ObjectId; metadata timestamps bên trong JSON giữ ISO string, không tự đổi sang BSON Date. Các field createdAt/updatedAt của task vẫn là BSON Date.

Không cần field descriptionFormat/descriptionVersion riêng vì object đã có format/schemaVersion. `tasks.version` là optimistic concurrency của task, khác `description.schemaVersion` là phiên bản contract. Schema mới hơn chưa hỗ trợ phải báo không tương thích, không âm thầm strip field hoặc downgrade.

```dart
// Flutter: map từ API -> model -> validate -> editor/reader.
final document = DisNoteDocument.fromJson(
  Map<String, Object?>.from(taskJson['description'] as Map),
);
final result = DisNoteValidator.validate(document);
if (!result.isValid) throw const FormatException('task.description.invalid');

// Sau khi edit: truyền object map trong body JSON của API.
final payload = <String, Object?>{
  'description': editedDocument.toJson(),
  'expectedVersion': taskVersion,
};
// HTTP client encode cả payload một lần; không jsonEncode field description thêm lần nữa.
```

```typescript
// NestJS application boundary: actual library validator, không chỉ @IsObject().
import { createDefaultRegistry, validateDocument } from '@disnote/core';
const result = validateDocument(input.description, { registry: createDefaultRegistry() });
if (!result.ok) {
  // Mapper chuyển issues thành lỗi validation của API.
  throw new Error('task.description.invalid');
}
// Persist object sau validate bằng repository, optimistic task version và transaction.
// Mongoose: dùng Mixed cho description + library validation; không strict-schema strip props/plugin blocks.
// Không lưu nguyên request tùy ý; các field task khác vẫn whitelist theo DTO.
```

Code trên minh họa boundary; chưa triển khai NestJS/Flutter app và không import source thư viện vào repo Planner. Backend chỉ cần package core đã pin phiên bản tương thích SDK Flutter.

## Ảnh, mention và bản nộp review

- Image block dùng `{type:'image', version:1, props:{assetId:'<24-hex-id>', alt:'...'}}`; assetId trong JSON là string. `assets._id` vẫn là ObjectId ở MongoDB; không có mảng attachments ở task hoặc snapshot. Service kiểm string ID, tải asset và kiểm asset.taskId trước cấp URL; không lấy metadata trong JSON làm quyền truy cập.
- Flutter DisNoteDocumentView dùng assetResolver để map ID → signed URL R2 ngắn hạn. Không lưu signed URL hoặc binary vào description.
- Mention inline theo SDK: `{type:'mention', entityType:'user', entityId:'<user-id>', label:'Minh'}`. EntityId mới là định danh; label chỉ hiển thị. tasks.mentions[] là danh sách ObjectId suy ra ở server từ JSON đã validate; không nhận mảng khác mâu thuẫn nội dung. Ảnh/file được xác định trực tiếp bằng cách duyệt blocks trong description, không lưu thêm attachments[] trùng lặp.
- Block tree/custom props được giữ nguyên; giới hạn loại asset/reference và plugin theo policy app ở boundary, không tự xóa unknown block chỉ vì không render được.
- Khi submission, snapshot.description copy nguyên JSON bằng deep clone. Review luôn nhìn đúng nội dung lúc nộp, không trỏ đến JSON mutable của task hiện tại.

task-description.sample.json có text + mention + link + image thực theo contract và đã được dùng kiểm tra cùng sample-data.ejson. Ảnh metadata/PR vẫn là dữ liệu giả, không tải nội dung từ R2/GitHub.

## Kiểm tra tái lập

```powershell
# Nếu @disnote/core đã cài ở project: node verify-document-contract.mjs
# Hoặc dùng build của checkout thư viện, không sửa thư viện:
$env:PLANNER_DISNOTE_CORE_MODULE = '<absolute-path-to-core-dist>/index.js'
python generate_design.py
```

MongoDB validators chỉ kiểm envelope JSON và kiểu object; block semantics được kiểm bằng actual library validator. Sample checks gồm canonical document hợp lệ, round-trip JSON, string thay object bị từ chối, thiếu blocks, schemaVersion tương lai và image assetId rỗng. Đây là kiểm tra data contract bằng Node; không phải Flutter UI test hay MongoDB integration test.

# Description, task_updater và minh chứng tùy chọn

Cập nhật 21/11/2026. Các quyết định này thay thế cách vẽ/naming gây nhầm trong bản trước.

## Một field nội dung duy nhất

`tasks.description: object` chính là toàn bộ DisNoteDocument JSON. Không có field `documentJson`, `DisNoteDocument JSON v1` hay một bản description thứ hai. Dòng EMB trong ERD cũ chỉ là chú thích nhưng dễ bị hiểu nhầm; ERD hiện chỉ vẽ các field thật.

Ảnh/file nằm trong block của description, ví dụ:

```json
{
  "id": "pln5-image",
  "type": "image",
  "version": 1,
  "props": {"assetId": "0000000000000000000002bd", "alt": "Image preview"}
}
```

Không có `tasks.attachments[]` hoặc `snapshot.attachments[]`. Muốn lấy file của description thì duyệt block tree/content theo contract thư viện. `assets` chỉ chứa objectKey/filename/MIME/size để quản lý binary ở R2. `assets.taskId` xác định task sở hữu file để kiểm tra quyền; không tạo một khu vực attach file riêng trên task. Không dùng metadata field trong document làm bằng chứng quyền truy cập.

Submission snapshot vẫn giữ bản deep-copy description: đó là nội dung tại thời điểm nộp review, không phải field nội dung thứ hai của task. Không garbage-collect asset chỉ vì description hiện tại không dùng nữa: phải kiểm tra các snapshot còn được giữ, evidence và tham chiếu file hợp lệ khác.

## Người tạo task và người cập nhật

| Field | Ý nghĩa |
|---|---|
| tasks.creator | User tạo task ban đầu |
| tasks.assignee[] | Những user được giao task |
| task_updates.task_updater | User thực hiện lần cập nhật cụ thể |
| task_updates.update_type | Loại thao tác được ghi trong lịch sử |
| task_updates.status | Trạng thái task sau thao tác |
| task_updates.progress | % hoàn thành sau thao tác |

Đổi `task_updates.creator` thành `task_updater`; đổi `kind` thành `update_type` cho rõ nghĩa. Người review cũng có thể là task_updater của event review; không suy ra mọi updater đều là assignee. Chỉ các loại thao tác progress/started/submission mới dùng quyền cập nhật của assignee; approval/rejection dùng quyền reviewer, tạo/move/assign dùng policy tương ứng.

| update_type | Loại thao tác |
|---|---|
| created | Tạo task |
| started | Bắt đầu làm |
| progress | Báo tiến độ và nội dung đã làm |
| submission | Nộp kết quả chờ review |
| review_commented | Review một lần cập nhật mà chưa quyết định Done |
| approved | Chấp thuận bản nộp |
| changes_requested | Yêu cầu sửa |
| edited | Sửa nội dung task |
| moved | Chuyển topic/thứ tự |
| assigned | Đổi người được giao |
| reopened | Mở lại task |

update_type cho biết **đã làm thao tác gì**; status cho biết **task đang ở trạng thái nào**. Ví dụ hai update progress đều có status=in_progress nhưng có % và summary khác nhau. Field này không liên quan việc có GitHub hay không.

## GitHub không bắt buộc

Task thường, task không liên quan code và cập nhật tiến độ đều hợp lệ mà không có repository/PR. Cập nhật thường có thể không có cả field evidence. Khi nộp review vẫn cần minh chứng theo requirement, nhưng có thể là ảnh/link thường/PR, không ép dùng GitHub.

Ba hình dạng evidence riêng biệt:

```javascript
// 1. Ảnh có sẵn trong nội dung task/bản nộp.
{ type: 'image', assetId: imageAssetId }

// 2. Link demo, tài liệu hoặc kết quả công việc bất kỳ.
{ type: 'link', url: 'https://example.com/review/pln-3' }

// 3. Chỉ khi người dùng chủ động đính kèm PR.
{
  type: 'pull_request',
  url: 'https://github.com/example/planner-backend/pull/12',
  github: { repositoryId: 'DEMO_BACKEND', number: 12 }
}
```

`github` chỉ tồn tại trong biến thể pull_request, không nằm ở cấp task_updates và không nằm ở evidence image/link. JSON schema dùng oneOf + additionalProperties:false cho từng biến thể: image/link chứa github bị từ chối, PR thiếu repositoryId/number bị từ chối, update nhét githubRepositoryId trực tiếp cũng bị từ chối.

Chỉ nhánh PR cần kiểm tra repository nằm trong workspaces.repositories[] của workspace task cha, GitHub App có quyền và URL khớp repo/PR number. Link thường và ảnh không phải qua kiểm tra GitHub. Workspace có thể kết nối nhiều repo, nhưng việc kết nối không gán mọi task vào mọi repo.

`evidence[].type` phân biệt **loại minh chứng**; `task_updates.update_type` phân biệt **loại thao tác**. Ví dụ submission có thể chứa image, link hoặc pull_request; progress có thể không có evidence.

## Dữ liệu mẫu kiểm chứng

task-updates-examples.ejson có bốn trường hợp:

1. PLN-2 cập nhật 60%: task_updater=Minh, update_type=progress, không có evidence/GitHub.
2. PLN-1 nộp review bằng PR: GitHub chỉ nằm trong evidence pull_request.
3. PLN-3 nộp review bằng link thường: không có GitHub.
4. PLN-5 nộp review bằng ảnh trong description: không có GitHub.

Đã cập nhật schema, dữ liệu mẫu, tham chiếu, tài liệu và ERD tương ứng. Kiểm tra contract JSON vẫn dùng actual DisNote validator; không thay đổi thư viện hay claim đã triển khai backend/UI.

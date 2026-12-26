# Planner — Thiết kế tối giản với embed

Thiết kế cập nhật theo yêu cầu ngày 21/11/2026: membership nằm trong user; nhiều assignee nằm trong task; role toàn hệ thống chỉ `admin` và `user`. Toàn bộ 8 collection nằm trên một trang draw.io. Đây là proposal để triển khai; chưa sửa DB thật hoặc tạo backend.

> Bản chạy hiện tại dùng MongoDB standalone. Xem [hướng dẫn triển khai](../../deploy/README.md) và schema trong `planner-backend/src/infrastructure/database/planner.schemas.ts`. Các file demo bên dưới sử dụng DB riêng, chỉ để kiểm tra thiết kế ban đầu.

## Collections còn lại

| Collection | Trách nhiệm |
|---|---|
| users | Firebase identity, tên, email, role/status và workspace_owner/workspace_member |
| workspaces | Thông tin workspace, joinCode, bộ đếm mã task, repositories[] embed |
| workspace_invitations | Mời bằng email, token hash, hạn và trạng thái |
| topics | Gom nhóm và sắp xếp task |
| tasks | Snapshot task, creator, assignee[], mentions[] |
| task_updates | Lịch sử hợp nhất: tạo/tiến độ/trạng thái/review/move/assignment; evidence[] embed |
| task_reviews | Review một lần cập nhật cụ thể hoặc bản nộp hiện tại |
| assets | Metadata ảnh R2 sử dụng trong mô tả/minh chứng; không phục vụ avatar |

Đã bỏ workspace_members, task_assignees, auth_sessions, view_preferences, mentions, task_events, task_evidence, repositories, notifications, outbox_events dưới dạng collection riêng. Không thêm user_profile. Không có fcmTokens/fcmTokensVersion, avatar/avatarMediaId, onboardingCompleted, lastLoginAt, dateOfBirth, giới tính, bio hoặc dữ liệu sở thích từ project cũ. List/Kanban lưu local; cảnh báo deadline tính từ query trong app. Nếu cần push/email bền vững sau này mới bổ sung pipeline notification.

## Chính xác ý nghĩa hai mảng trong user

- workspace_member: tất cả workspace user tham gia, BAO GỒM workspace họ sở hữu.
- workspace_owner: tập con của workspace_member, dùng xác định quyền owner.
- Owner/member đều có role user; role admin không đại diện owner. Tài khoản admin trong seed không tham gia workspace nào.
- Chỉ lưu ObjectId, không copy toàn bộ document workspace/user. Task.assignee là ObjectId[], vẫn giao được nhiều người.
- Chọn một owner/workspace cho MVP. Nguồn xác định owner duy nhất là users.workspace_owner; workspaces KHÔNG lưu ownerId hoặc danh sách members để tránh ba nguồn dữ liệu đồng bộ.
- Không đặt unique cho workspace_member: nhiều user phải được chứa cùng workspaceId. workspace_owner cũng dùng index thường; bất biến một owner/workspace được giữ trong service bằng cách tuần tự hóa các lệnh trong một tiến trình và kiểm tra version workspace.

```javascript
// Hình dạng rút gọn, minh họa ObjectId bằng tên biến.
const user = {
  firebaseUid: 'firebase_uid', email: 'thang@example.com', displayName: 'Thang',
  role: 'user', status: 'active',
  workspace_owner: [workspaceId], workspace_member: [workspaceId]
};
const task = {
  workspaceId, key: 'PLN-2', title: 'Progress timeline',
  creator: thangId, assignee: [linhId, minhId],
  status: 'in_progress', progress: 60
};
```

Kiểm tra member bằng users._id + workspace_member; kiểm tra owner bằng workspace_owner. Khi lấy danh sách team, query users theo workspace_member. App không phải join membership/assignment collection nữa. Không phát biểu rằng embed tự động làm mọi query rẻ hơn: đây là lựa chọn theo quy mô nhỏ và luồng dùng của bạn.

## Mã tham gia và JSON description

Workspace có joinCode unique và joinCodeExpiresAt optional. Mã mẫu PLN7K9M2QX (dữ liệu giả). Có thể tham gia bằng mã hoặc lời mời email; xem join-and-document-design.md về join/rotate/revoke và phân quyền.

Task.description và snapshot.description lưu nguyên object DisNoteDocument JSON từ SDK. Không lưu Markdown/HTML hoặc chuỗi jsonEncode. Block ảnh dùng props.assetId; mention dùng entityId chuỗi. Xem task-description.sample.json và ví dụ Flutter/NestJS trong join-and-document-design.md.

Đã bỏ workspaceId khỏi task_updates, task_reviews và assets: suy ra qua taskId -> tasks.workspaceId. Quyền đọc/ghi phải kiểm tra task cha trước khi query child; không tin taskId do client đưa mà bỏ kiểm tra membership.

## Quy tắc ghi dữ liệu

1. Tạo workspace: tạo workspace và $addToSet cả hai mảng của owner. Thử hoàn tác workspace nếu thao tác thứ hai lỗi. Dùng Firebase UID đã verify để xác định user; không nhận role/userId từ client làm quyền.
2. Accept invite: email Google đã verify và normalize phải khớp invite; pending và chưa hết hạn. Transaction chuyển accepted và $addToSet workspace_member. Invite cho thành viên thường không thêm workspace_owner.
3. Chuyển owner: xác thực owner hiện tại, owner mới là member active; kiểm tra version, thêm quyền owner mới rồi gỡ quyền owner cũ. Owner cũ vẫn là member. Owner không được leave trước khi chuyển quyền.
4. Rời/xóa member: ghi cùng workspace version, $pull workspace_member và gỡ user khỏi tasks.assignee. Giữ creator và lịch sử làm audit; không rewrite lịch sử, snapshot hoặc mention cũ. Khi cần thông tin user đã rời, vẫn đọc user theo ID với quyền xem task. Mọi command đổi quyền/assign/update task phải chạy tuần tự trong một instance backend để tránh race với remove-member.
5. Assign: chỉ nhận các user active thuộc workspace_member. $addToSet/$pull để tránh trùng; assignee=[] hợp lệ khi chưa giao. Thay đổi assignment ghi task_updates update_type=assigned với changes.before/after.
6. Tạo task: tăng nguyên tử workspaces.nextTaskNumber (có thể nhảy số khi tạo lỗi), key = taskPrefix bất biến + số được cấp, unique toàn hệ thống. Không lưu thêm number vì key đã đủ tra cứu. Prefix không đổi sau khi tạo. Seed nextTaskNumber=6 vì đã có PLN-1..5.
7. Sửa task: compare-and-set {_id,workspaceId,version:expectedVersion}, tăng version, ghi pendingHistory cùng document task rồi đồng bộ sang task_updates và task_reviews theo ID. version cần để tránh hai người ghi đè tiến độ; không phải field trang trí. Khi sửa description/assignment/topic, changes lưu before/after liên quan. Di chuyển topic cùng workspace; topicId omitted = task đứng riêng. position Decimal128 cho kéo thả; sort position rồi _id và cân lại khi cần.
8. User role/status, mảng owner/member và mọi FK chỉ được server cập nhật theo policy. Admin quản lý hệ thống; không mặc định vượt qua quyền đọc task của mọi workspace nếu chưa có policy riêng. Không lưu raw token Firebase/Google hoặc private GitHub credentials trong document/demo.

MongoDB validator kiểm tra shape/type/enum/range/uniqueItems trong document. Tham chiếu và quan hệ liên collection, một owner/workspace, owner là member, assignee cùng workspace đều là kiểm tra của service; chỉ khai báo ref không enforce được chúng.

## Đặt tên field task_updates

- task_updater là user thực hiện lần cập nhật; tasks.creator vẫn là người tạo task ban đầu.
- update_type (đổi từ kind) mô tả loại thao tác trong lịch sử, không phải status task và không phải loại minh chứng. Ví dụ progress, submission, approved, changes_requested.
- evidence[].type chỉ phân biệt image/link/pull_request; github chỉ nằm trong nhánh pull_request.
- Mỗi hàng trong ERD là field thật. description: object chính là toàn bộ DisNoteDocument JSON, không có field document JSON thứ hai.

Xem task-content-and-update-design.md và task-updates-examples.ejson.

## Tiến độ, lịch sử và review

| Thao tác | Quy tắc |
|---|---|
| Tạo mới | todo, 0%; creator là người tạo task; assignee có thể rỗng |
| Bắt đầu | assignee active chuyển in_progress; lý do/summary bắt buộc |
| Update | assignee ghi summary và % vào task_updates; task giữ snapshot mới nhất |
| Nộp review | tạo update update_type=submission, evidence không rỗng, status=in_review, progress=100 |
| Review giữa chừng | task_reviews verdict=comment trỏ đúng updateId; không tự đổi status |
| Approve | reviewer member active không phải assignee của submission; approved đúng submission hiện tại mới đưa task về done, 100% |
| Yêu cầu sửa | changes_requested đúng submission hiện tại, summary/comment bắt buộc; chuyển in_progress, progress 0..99 |
| Reopen Done | owner thực hiện kèm lý do và progress 0..99; tạo vòng nộp mới trước khi approve |

Review policy là đề xuất MVP: một reviewer hợp lệ approve là đủ. Creator không đồng nghĩa assignee/reviewer. 100% in_progress vẫn có thể tồn tại nhưng chưa nộp nên vẫn bị báo overdue. Không tự done khi PR merge. Không thêm cancelled/priority/custom status vì chưa cần cho yêu cầu hiện tại.

task_updates hợp nhất lịch sử trước đây chia task_updates/task_events. Mỗi command đổi task hoặc comment review tạo một log có taskVersion; log chứa status/progress của thời điểm đó. currentUpdateId trỏ lần báo tiến độ/submission gần nhất (không trỏ review event), còn tasks.status/progress là snapshot hiện tại. Sau reject, currentUpdateId có thể tạm còn trỏ submission bị reject; review phải kiểm tra cả status và version. Khi assignee update lại, currentUpdateId đổi sang bản progress mới.

Submission giữ snapshot immutable gồm title, description (toàn bộ DisNoteDocument JSON), assignee, mentions và evidence[]. Review trỏ cố định vào bản đó. Khi đang in_review mà sửa nội dung/assignment/minh chứng phải rút bản nộp theo version và nộp lại, không sửa âm thầm dưới approval cũ. Review event changes.reviewId liên kết record review, không tạo collection audit nữa.

## Workspace kết nối N repo GitHub

Mỗi workspace chứa repositories: object[], từ 0 repo lúc mới tạo đến N repo đã kết nối. Mỗi phần tử là {githubId, fullName, installationId}; đây là dữ liệu nhúng trong workspaces, không tạo collection repository riêng. Mẫu có hai repo example/planner-backend và example/planner-flutter; xem workspace-repositories.sample.json. Một installation có thể cấp quyền nhiều repo nên installationId có thể lặp; githubId không được lặp trong cùng workspace. Chỉ owner kết nối/ngắt repo qua backend, kiểm quyền GitHub App trước khi ghi. Chống ghi trùng bằng atomic update có điều kiện repositories.githubId != id; đổi metadata theo githubId, không theo fullName. Không lưu access token/private key trong mảng này.

Task/task_update không tự động thuộc một repo chỉ vì workspace kết nối repo. Chỉ khi người dùng gắn minh chứng PR, mới đối chiếu evidence.github.repositoryId với một phần tử repositories[].githubId. Progress, ảnh hoặc link thường vẫn không cần GitHub.

## Embed bổ sung để giảm collection

- workspaces.repositories[]: {githubId, fullName, installationId}. Validate githubId không trùng trong cùng workspace ở service. Chỉ evidence type=pull_request mới lưu github.repositoryId + github.number + URL và kiểm tra repo đã được liên kết workspace. GitHub SDK kiểm quyền installation; không clone/dồng bộ mọi PR.
- tasks.mentions[] và task_updates.mentions[]: ObjectId user được tag; khi tạo/sửa tag phải là member active. Mention lịch sử không bị xóa khi user rời. Không có collection mention riêng.
- Không có tasks.attachments hay snapshot.attachments. Ảnh/file được nhúng thành block bên trong description, props.assetId trỏ metadata assets. API kiểm tra task cha rồi trả signed URL ngắn hạn; assets.taskId chỉ định phạm vi sở hữu, không có nghĩa file được attach trực tiếp lên task.
- task_updates.evidence[] là optional; cập nhật thường không có field này. Khi nộp review, dùng image {type,assetId}, link {type,url}, hoặc pull_request {type,url,github:{repositoryId,number}}. Chỉ biến thể PR được có github, các biến thể khác bị validator từ chối nếu mang field GitHub. Không bắt buộc task hay lần cập nhật phải gắn repo/PR. Seed có đủ submission PR, link thường và ảnh.
- task_reviews vẫn tách vì người review ghi độc lập trên từng lần cập nhật và cần truy vấn lịch sử rõ ràng. assets vẫn tách vì cùng ảnh có thể xuất hiện trong mô tả và minh chứng, cần một metadata/objectKey thống nhất. Invitations tách để quản lý token/hạn và truy vấn lời mời rõ ràng. Đây là ba collection giữ lại có mục đích cụ thể.

## Deadline, filter và thống kê

overdue = dueAt < now và status in [todo,in_progress]. In_review 100% chưa Done nhưng không báo trễ theo requirement. Task bị trả sửa quá hạn sẽ xuất hiện lại trong danh sách overdue. Query mỗi lần mở app/refresh để hiện badge/banner; không có notification history/push/offline delivery trong bản tối giản. Các mốc được lưu UTC và hiển thị giờ Việt Nam.

Workspace progress = trung bình tasks.progress; doneRatio tính riêng. Không lưu tổng progress hoặc overdue flag dễ lệch. Topic/task không có task con trả count=0 và progress=0. Key unique để tìm chính xác; title dùng text index cho tìm từ. Tìm substring/không dấu/autocomplete là phần mở rộng, không suy ra từ text index. Whitelist filter status/progress/topic/creator/assignee/dueAt/createdAt; không nhận query MongoDB tùy ý từ client. Index assignee là multikey; không ghép nhiều field array độc lập vào cùng compound index.

## Mẫu đối chiếu

| Task | Creator | Assignee embed | Status | % |
|---|---|---|---|---:|
| PLN-1 | Thang | [Linh] | done | 100 |
| PLN-2 | Thang | [Linh, Minh] | in_progress | 60 |
| PLN-3 | Thang | [Minh] | in_review | 100 |
| PLN-4 | Thang | [] | todo | 0 |
| PLN-5 | Thang | [An] | in_progress | 80 |

Thang: role=user, workspace_owner=[Planner], workspace_member=[Planner]. Linh/Minh/An: role=user, workspace_owner=[], workspace_member=[Planner]. Admin: role=admin, hai array rỗng. Workspace progress=68%; Done=20%. PLN-2 overdue tại 19/11/2026 10:00 GMT+7. PLN-5 có snapshot submission 100%, review changes_requested, progress mới 80%. Không copy profile từ ảnh project cũ.

## Kiểm chứng thư viện

URL đã yêu cầu: https://document.disnote.app/vi/docs/flutter/overview/ . URL không truy cập được trong phiên 20/11/2026; đã đối chiếu tài liệu và mã nguồn cục bộ chính thức của DisNote-Document-Library: docs/FLUTTER.md, sdks/flutter/lib/src/model.dart, packages/disnote/src/core/model/document.ts và validator. Dùng validateDocument với default registry để kiểm tra JSON mẫu và mọi snapshot bằng build local; kết quả trong document-contract-report.json, không coi đó là kiểm thử Flutter UI hay bản đang deploy.

## Files và chạy thử

- planner-erd.drawio: toàn bộ 8 collection, một trang. Bảng hiện target cạnh mọi FK; chỉ vẽ quan hệ chính để dễ đọc. Array tham chiếu biểu diễn membership N:M và assignment N:M.
- planner-erd-one-page.png: preview cùng geometry với XML.
- sample-data.ejson: Extended JSON giữ ObjectId/Date/Decimal128/Long, không phải response API.
- collection-validators.json và indexes.json: shape/index đề xuất.
- model.json và data-dictionary.md: schema/embedded field đầy đủ.
- setup.mongosh.js, seed.mongosh.js, queries.mongosh.js: demo cố định planner_embedded_demo, từ chối collection có sẵn/nonempty; không drop hoặc migrate DB cũ.

```powershell
# Trong thư mục database, dùng MongoDB standalone cho demo:
mongosh "mongodb://127.0.0.1:27017" --file setup.mongosh.js
mongosh "mongodb://127.0.0.1:27017" --file seed.mongosh.js
mongosh "mongodb://127.0.0.1:27017" --file queries.mongosh.js
```

Setup và seed ghi tuần tự. Nếu bị ngắt, demo có thể chỉ chứa một phần dữ liệu. Script từ chối ghi đè collection đã có dữ liệu. Bản triển khai Planner dùng `scripts/prepare-database.mjs` riêng.

Chạy python generate_design.py để tái sinh toàn bộ artifact; python verify_design.py kiểm tra schema, ID, embed, tenant và lịch sử. Không triển khai migration từ project cũ: dữ liệu ảnh chỉ làm tham khảo phong cách, không phải schema nguồn cho Planner.

Nguồn requirement gốc được ghi lại trong requirement-snapshot.md; ảnh project cũ được dùng làm tham khảo. Các lựa chọn embed trong tài liệu này theo chỉ dẫn mới của bạn và thay thế thiết kế 18 collection trước đó.

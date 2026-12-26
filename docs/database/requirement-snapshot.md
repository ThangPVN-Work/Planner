# Requirement source snapshot

Read 19/11/2026; source: https://docs.google.com/spreadsheets/d/1PqjAJFfACQRpSJL8R6daGKeeG-cFYFFubVfbj-eg7JI/edit?gid=0

Original nonempty cells, retaining source row numbers. ERD tab is empty.

## Requirement

- Row 1: A: Các tính năng chính cho Planner
- Row 2: A: STT | B: Cụm tính năng | C: Tính năng | D: Mô tả tính năng | E: Actor | F: Mức độ ưu tiên | G: Nằm trong MVP mấy | H: Ghi chú
- Row 3: A: 1.0 | B: Authentication | C: Đăng kí/ Đăng nhập | D: Là người dùng tôi có thể đăng kí và đăng nhập chỉ thông qua phương thức sử dụng Google | E: Tất cả người dùng | F: P0 | G: 1.0 | H: Tính năng cốt lõi
- Row 4: C: Đăng xuất | D: Là người dùng tôi có thể đăng xuất được tài khoản của mình | E: Tất cả người dùng | F: P0 | G: 1.0
- Row 5: C: Đổi mật khẩu | D: Không có tính năng đổi mật khẩu trong đây | E: Tất cả người dùng | F: P2 | G: 1.0
- Row 6: A: 2.0 | B: Hồ sơ | C: Chỉnh sửa tên trong profile | D: Là người dùng tôi có thể điều chỉnh được tên hiển thị của mình | E: Tất cả người dùng | F: P2 | G: 1.0
- Row 7: A: 3.0 | B: Workspace | C: Tạo workspace | D: Là người dùng tôi muốn mình có thể tạo được workspace | E: Tất cả người dùng | F: P0 | G: 1.0
- Row 8: C: Chỉnh sửa workspace | D: Là WO tôi muốn mình có thể chỉnh sửa được các workspace bên trong | E: WO | F: P2 | G: 1.0
- Row 9: C: Mời người khác vào workspace | D: Là WO tôi muốn mình có thể mời được người khác vào workspace của mình | E: WO | F: P0 | G: 1.0
- Row 10: C: Xem thông tin workspace | D: Là WM tôi muốn mình có thể xem được thông tin workspace | E: WM | F: P2 | G: 1.0
- Row 11: C: Kết nối workspace với repo | D: Là WO tôi muốn mình có thể kết nối được với nhiều repo trong một project | E: WO | F: P0 | G: 1.0
- Row 12: A: 4.0 | B: Task | C: Tạo topic task | D: Là WM tôi có thể tạo được một cụm task để có thể gom nhóm các task lại tracking cho dễ | E: WM | F: P0 | G: 1.0
- Row 13: C: Tạo task 1 | D: Là WM tôi có thể tạo được task, task này có thể gắn vào một topic hoặc chỉ đơn giản là đứng một mình | E: WM | F: P1 | G: 1.0
- Row 14: C: Tạo task 2 | D: Là WM tôi muốn mình có thể tạo được task mà có Title, Description rõ ràng, có thể gắn linh hoạt hình ảnh hoặc link | E: WM | F: P2 | G: 1.0
- Row 15: C: Tạo task 3 | D: Là WM tôi có thể nhắc tên bất kì một ai trong cái task đó | E: WM | F: P0 | G: 1.0
- Row 16: C: Tracking task 1 | D: Là WM tôi muốn thấy được một task có đầy đủ status | E: WM | F: P0 | G: 1.0
- Row 17: C: Tracking task 2 | D: Là WM tôi muốn biết được khi task đang được làm thì người được giao task có thể cập nhật tiến độ, và mọi người sẽ xem được lịch sử cập nhật tiến độ đó | E: WM | F: P0 | G: 1.0
- Row 18: C: Tracking task 3 | D: Là WM tôi muốn cập nhật tiến độ theo phần trăm hoàn thành, và mỗi lần cập nhật sẽ có ghi log lại rằng là mô tả giai đoạn hiện tại là gì, đang đến đâu rồi? | E: WM | F: P0 | G: 1.0
- Row 19: C: Tracking task 4 | D: Là WM tôi muốn có thể giao task cho một hoặc nhiều người | E: WM | F: P0 | G: 1.0
- Row 20: C: Tracking task 5 | D: Là WM tôi muốn có thể review tiến độ theo từng lần cập nhật hoặc có thể review sau khi task chuyển sang trạng thái chờ review | E: WM | F: P0 | G: 1.0
- Row 21: C: Tracking task 6 | D: Là WM tôi muốn mình có thể gắn được PR của mình vào trong task để người dùng có thể review và tracking dễ dàng | E: WM | F: P0 | G: 1.0
- Row 22: C: Tra cứu task 1 | D: Là WM tôi muốn mỗi task phải có id rõ ràng để có thể tra cứu một cách nhanh nhất nếu cần đưa task | E: WM | F: P0 | G: 1.0
- Row 23: C: Tra cứu task 2 | D: Là WM tôi muốn tra cứu task bằng nhiều cách ví dụ như tên, hay bằng id đều được | E: WM | F: P0 | G: 1.0
- Row 24: C: Tra cứu task 3 | D: Là WM tôi muốn tra cứu task thông qua filter, ngày tạo hoặc bằng tất cả những thuộc tính mà task đó có | E: WM | F: P0 | G: 1.0
- Row 25: C: Task description | D: là WM tôi muosn description task phải cho phép gắn hình ảnh vào, và có thể nhấn vào để xem chi tiết hình ảnh | E: WM | F: P0 | G: 1.0
- Row 26: C: Kéo thả task | D: Là WM tôi có thể kéo thả task một cách linh hoạt giữa các topic với nhau | E: WM | F: P0 | G: 1.0
- Row 27: C: Kanban view | D: Là WM tôi có thể đổi linh hoạt giữa 2 trạng thái là Kanban view và List View | E: WM | F: P0 | G: 1.0
- Row 28: C: Cách tracking task 1 | D: Là WM tôi muốn xem task rõ ràng theo cách: nếu như chưa làm thì mặc định là 0% và khi qua In review thì sẽ được mặc định là 100%, nhưng 100% chưa chắc là task done mà phải chờ review | E: WM | F: P0 | G: 1.0
- Row 29: C: Cách tracking task 2 | D: Là WM tôi muốn có những ràng buộc nhất định, ví dụ khi tôi chuyển trạng thái bắt buộc phải có lí do hay ràng buộc gì đó, nếu tôi chuyển từ Ingrogress sang trạng thái In review thì phải kèm theo minh chứng để review | E: WM | F: P0 | G: 1.0
- Row 30: C: Thông tin task | D: Là WM tôi muốn task phải có đầy đủ ngày tạo và deadline, nếu task nào mà quá deadline vẫn chưa nằm trong trạng thái In review thì sẽ được báo động | E: WM | F: P0 | G: 1.0

## Techinical

- Row 1: A: Công nghệ cho Planner
- Row 2: A: STT | B: Nội dung | C: Công nghệ | D: Note
- Row 3: A: 1.0 | B: Backend | C: NestJS
- Row 4: A: 2.0 | B: Database | C: Mongo
- Row 5: A: 3.0 | B: Cache | C: Redis
- Row 6: A: 4.0 | B: Authentication | C: Firebase
- Row 7: A: 5.0 | B: Storage | C: Cloudflare R2
- Row 8: A: 6.0 | B: SDK | C: Github SDK
- Row 9: A: 7.0 | B: Front-end | C: Flutter | D: Có thể build đồng thời cả app android và web
- Row 10: A: 8.0 | B: Protocol | C: GraphQL/Restfull API

## ERD


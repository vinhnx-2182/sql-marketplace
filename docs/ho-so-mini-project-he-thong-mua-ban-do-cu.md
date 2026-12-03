# Hồ sơ Mini-project

> Chương trình đào tạo tech stack Node.js — Tài liệu bối cảnh dùng chung

## Hệ thống mua bán đồ cũ

**Thời lượng:** khoảng 15 phút đọc thuần. Đọc một lần trước khi bắt đầu bất kỳ học phần nào trong lộ trình.

Phiên bản 1.0 | Ngày phát hành: Tháng 10/2026

---

Xuyên suốt lộ trình học Node.js, bài tập của mọi học phần (SQL, Git, TypeScript, Node.js, NestJS, Mock Project, Extension) đều lấy bối cảnh từ **một hệ thống duy nhất: hệ thống mua bán đồ cũ**. Tài liệu này là bản mô tả chuẩn của hệ thống đó — nghiệp vụ, tác nhân, quy tắc và dữ liệu — để tra cứu bất cứ lúc nào trong quá trình học.

> 💡 **Lưu ý**
>
> Bài tập của mỗi học phần **tự chạy độc lập**: dữ liệu/code khởi đầu được cung cấp ngay trong đề, không cần làm bài của học phần trước. Tài liệu này dùng để hiểu bối cảnh chung — kể cả khi bạn vào lộ trình từ giữa chừng (ví dụ bỏ qua học phần SQL/Git), đọc tài liệu này là nắm đủ bối cảnh.

## Lịch sử sửa đổi (Amendment Record)

| Phiên bản | Ngày hiệu lực | Loại | Nội dung | Người soạn |
|---|---|---|---|---|
| 1.0 | 10/2026 | Tạo mới | Phát hành lần đầu theo chương trình cải tiến (Master Plan v2.0): bối cảnh hệ thống mua bán đồ cũ dùng chung cho mọi học phần; 7 quy tắc nghiệp vụ cốt lõi; từ điển dữ liệu 5 thực thể; bảng ánh xạ học phần với khía cạnh hệ thống. | HuongNT |

## 1. Hệ thống mua bán đồ cũ là gì?

Đây là một sàn giao dịch trực tuyến kiểu Chợ Tốt / Facebook Marketplace thu nhỏ: nơi mọi người **đăng bán đồ đã qua sử dụng** (xe đạp, điện thoại, bàn ghế, sách...) và **tìm mua đồ cũ giá tốt**. Hệ thống đứng giữa kết nối người bán và người mua, quản lý tin đăng, đơn mua và đánh giá uy tín.

Một người dùng có thể vừa là người bán vừa là người mua — không có hai loại tài khoản riêng. Ai đăng tin thì với tin đó họ là người bán; ai đặt mua thì với đơn đó họ là người mua.

## 2. Tác nhân và luồng nghiệp vụ chính

### 2.1. Tác nhân

| Tác nhân | Vai trò trong hệ thống |
|---|---|
| Khách vãng lai | Chưa đăng nhập. Chỉ xem và tìm kiếm tin đăng. Muốn đăng tin hoặc đặt mua thì phải đăng ký tài khoản. |
| Người dùng | Đã đăng ký. Có thể đăng tin bán (khi đó là người bán), đặt mua tin của người khác (khi đó là người mua), và viết đánh giá sau giao dịch. |
| Quản trị viên | Duyệt/gỡ tin đăng vi phạm, khóa tài khoản. Xuất hiện chủ yếu ở các bài tập phân quyền (Mock Project trở đi). |

### 2.2. Luồng nghiệp vụ chính: từ đăng tin đến hoàn tất giao dịch

1. **Đăng tin:** người bán tạo tin đăng gồm tiêu đề, mô tả, giá, ảnh, danh mục. Tin mới ở trạng thái `available` (đang bán).
2. **Tìm kiếm và xem tin:** người mua duyệt theo danh mục, tìm theo từ khóa, lọc theo khoảng giá; kết quả trả về theo trang (phân trang).
3. **Đặt mua:** người mua bấm mua một tin đang bán → hệ thống tạo đơn (`Order`) ở trạng thái `pending` và chuyển tin đăng sang `reserved` (đang giữ chỗ) để người khác không mua trùng.
4. **Xác nhận và giao dịch:** người bán xác nhận đơn → hai bên tự liên hệ giao nhận, thanh toán. Đơn chuyển `confirmed`.
5. **Hoàn tất:** người mua xác nhận đã nhận hàng → đơn chuyển `completed`, tin đăng chuyển `sold` (đã bán).
6. **Đánh giá:** sau khi đơn hoàn tất, người mua viết đánh giá (số sao + nhận xét) về người bán. Điểm uy tín của người bán là trung bình các đánh giá.

**Nhánh hủy:** khi đơn còn ở `pending` hoặc `confirmed`, một trong hai bên có thể hủy → đơn chuyển `cancelled` và tin đăng quay về `available` để bán tiếp.

**Sơ đồ trạng thái tóm tắt:**

```text
Tin đăng (Post):
  available ──đặt mua──> reserved ──hoàn tất đơn──> sold
     ^                      │
     └──────đơn bị hủy──────┘

Đơn mua (Order):
  pending ──người bán xác nhận──> confirmed ──người mua nhận hàng──> completed
     │                               │
     └──────────────hủy──────────────┴──────────────> cancelled
```

## 3. Quy tắc nghiệp vụ cốt lõi

Mọi bài tập trong lộ trình đều tuân theo các quy tắc dưới đây — dù chúng xuất hiện dưới dạng ràng buộc SQL, kiểm tra kiểu trong TypeScript hay validation trong NestJS thì bản chất nghiệp vụ vẫn là một. Đề bài các học phần tham chiếu quy tắc theo số thứ tự (ví dụ: "áp dụng quy tắc 1").

1. **Không tự mua đồ của mình:** người mua không được đặt mua tin đăng do chính mình đăng.
2. **Chỉ mua được tin đang bán:** chỉ tin ở trạng thái `available` mới đặt mua được. Tin `reserved` hoặc `sold` thì không.
3. **Một tin — một đơn đang hoạt động:** tại một thời điểm, mỗi tin đăng chỉ có tối đa một đơn chưa kết thúc (pending/confirmed). Khi hai người bấm mua gần như cùng lúc, chỉ một người thành công.
4. **Trạng thái chỉ đi theo sơ đồ:** không nhảy cóc (ví dụ đơn không thể từ `pending` sang thẳng `completed`), không đi lùi (đơn `completed` không hủy được).
5. **Giá phải là số dương** (đơn vị VND, số nguyên). Tiêu đề tin không được để trống.
6. **Chỉ đánh giá sau giao dịch thật:** người mua chỉ được đánh giá người bán khi giữa hai bên có đơn `completed`, và mỗi đơn chỉ đánh giá một lần.
7. **Chỉ chủ tin mới sửa/xóa tin của mình** (trừ quản trị viên). Tin đã `sold` không sửa được nữa.

Ở Mock Project, toàn bộ 7 quy tắc trên là đặc tả nghiệp vụ bắt buộc phải hiện thực đầy đủ.

## 4. Từ điển dữ liệu cốt lõi

Hệ thống xoay quanh 5 thực thể. Tên thực thể và tên thuộc tính dùng tiếng Anh thống nhất trong mọi học phần (SQL đặt tên bảng/cột, TypeScript đặt tên type, NestJS đặt tên entity... đều theo đây).

### 4.1. Các thực thể

| Thực thể | Thuộc tính chính | Ghi chú |
|---|---|---|
| `User` | id, name, email, passwordHash, rating, createdAt | email là duy nhất. rating = điểm uy tín trung bình (0–5), tính từ Review. |
| `Category` | id, name, slug | Danh mục: Xe cộ, Đồ điện tử, Nội thất, Sách... Danh sách cố định, ít thay đổi. |
| `Post` | id, title, description, price, status, sellerId, categoryId, createdAt | Tin đăng. `status`: available \| reserved \| sold. `price`: số nguyên, VND. |
| `Order` | id, postId, buyerId, amount, status, createdAt, updatedAt | `status`: pending \| confirmed \| completed \| cancelled. `amount` chốt theo giá tin lúc đặt mua. |
| `Review` | id, orderId, reviewerId, revieweeId, stars, comment, createdAt | `stars`: 1–5. Mỗi `orderId` chỉ có một Review (quy tắc 6). |

### 4.2. Quan hệ giữa các thực thể

```text
User (người bán) 1 ──── n Post n ──── 1 Category
                          │
                          1
                          │
User (người mua) 1 ──── n Order ┘   (mỗi Order thuộc đúng 1 Post)
                          │ 1
                          │
                          0..1
                        Review ──── trỏ tới reviewer & reviewee (đều là User)
```

- Một `User` đăng nhiều `Post`; mỗi `Post` thuộc đúng một người bán và một `Category`.
- Một `Post` có thể có nhiều `Order` theo thời gian (do đơn bị hủy rồi có người khác mua), nhưng tối đa một đơn đang hoạt động (quy tắc 3).
- Mỗi `Order` hoàn tất sinh tối đa một `Review` — người viết là người mua, người được đánh giá là người bán.

**Ghi chú:** một số đề bài cung cấp phiên bản **rút gọn** của các thực thể trên (lược bớt thuộc tính) cho vừa phạm vi bài học. Bản trong tài liệu này là bản chuẩn; các bản rút gọn không mâu thuẫn với nó, chỉ lược bớt. Nếu phát hiện mâu thuẫn thực sự (khác tên, khác kiểu), báo lại cho Trainer.

## 5. Lộ trình học chạm vào hệ thống ở đâu?

Mỗi học phần khai thác một khía cạnh của hệ thống. Bạn đang học học phần nào, xem dòng tương ứng để định vị phần mình đang xây.

| Học phần | Khía cạnh của hệ thống được khai thác trong bài tập |
|---|---|
| SQL (nền tảng, cho đối tượng cần) | Thiết kế schema cho 5 thực thể; truy vấn thực tế: tìm tin theo danh mục/khoảng giá, thống kê doanh số người bán, tính điểm uy tín trung bình, JOIN đơn – tin – người dùng. |
| Git (nền tảng, cho đối tượng cần) | Quy trình làm việc trên repo của chính mini-project: nhánh theo tính năng (đăng tin, đặt mua), commit, merge, xử lý xung đột. |
| TypeScript | Mô hình hóa 5 thực thể thành type an toàn; generics cho khuôn phản hồi API, kho dữ liệu (Repository), phân trang; union type cho trạng thái tin/đơn. |
| Node.js | Viết các thao tác nghiệp vụ phía server: đọc/ghi dữ liệu tin đăng, xử lý bất đồng bộ (async) khi tạo đơn, tổ chức module, xử lý lỗi. |
| NestJS | Dựng REST API cho hệ thống: endpoint đăng tin, tìm kiếm + phân trang, đặt mua; validation theo quy tắc nghiệp vụ; xác thực người dùng; phân quyền quản trị viên. |
| Mock Project | Tích hợp tất cả thành hệ thống hoàn chỉnh chạy được — đây là nơi duy nhất yêu cầu ghép nối các phần với nhau, hiện thực đầy đủ luồng nghiệp vụ và 7 quy tắc ở mục 3. |
| Extension (tùy chọn, sau Mock Project) | Mở rộng hệ thống theo chiều sâu, chọn một trong hai hướng: vận hành và tích hợp (tác vụ nền xử lý thông báo khi có đơn mới, lưu ảnh tin đăng trên dịch vụ lưu trữ ngoài, triển khai tự động, tối ưu tốc độ đọc tin), hoặc hệ phân tán (tách nghiệp vụ thành dịch vụ riêng, truyền sự kiện qua hàng đợi, chịu tải khi nhiều người mua cùng lúc). |

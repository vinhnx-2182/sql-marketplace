# Lộ trình học SQL – Theo dõi tiến độ

> Khóa: SQL – Nền tảng Cơ sở dữ liệu quan hệ. Bối cảnh: [Hồ sơ Mini-project](ho-so-mini-project-he-thong-mua-ban-do-cu.md)
>
> Repo nộp bài: https://github.com/vinhnx-2182/sql-marketplace
>
> Học xong mục nào thì đổi `[ ]` thành `[x]`.

## Chuẩn bị

- [x] Bước 1 – Đọc Hồ sơ Mini-project
- [x] Bước 2 – Dựng database PostgreSQL 16 bằng Docker (container `sql-marketplace`, database `marketplace`)
- [x] Tạo repo GitHub `sql-marketplace` (public) với `bai1/` … `bai5/`

Lệnh hay dùng:

```bash
docker start sql-marketplace                                          # bật lại DB
docker exec -it sql-marketplace psql -U postgres -d marketplace       # vào psql
docker exec -i sql-marketplace psql -U postgres -d marketplace < bai1/bai1.sql   # chạy file
```

## Bài 1 – Thiết kế schema (tự viết từ database trống)

- [x] Kiến thức nền tảng
- [x] Kiến thức nâng cao (B)
- [x] Kiểm tra nhanh
- [x] Bài thực hành
- [x] Học cùng AI và tự đánh giá
- Bài tập (`bai1/bai1.sql`):
  - Cơ bản 1 – Ba bảng cốt lõi và ràng buộc
    - [x] (a) `CREATE TABLE` `users`, `categories`, `posts`: khóa chính tự tăng, `UNIQUE` cho `email`/`slug`, khóa ngoại, `price > 0` (QT5), `status` available/reserved/sold mặc định available, `created_at` mặc định `now()`
    - [x] (b) INSERT 2 người dùng, 8 danh mục, 3 tin đăng
    - [x] (c) `ALTER TABLE`: thêm cột `description TEXT` cho `posts`, ràng buộc `rating` 0–5 cho `users`
    - [x] Kiểm chứng: 4 lệnh INSERT sai (trùng email, `price = -5000`, `seller_id = 999`, `rating = 7`) đều bị từ chối, lỗi nêu đúng tên ràng buộc
  - Cơ bản 2 – Sửa thiết kế vi phạm chuẩn hóa (`orders_flat`)
    - [x] (a) Nêu 2 vấn đề kèm hậu quả cụ thể
    - [x] (b) DDL thay thế: `orders` (id, post_id, buyer_id, amount, status, created_at) và `post_images` (mỗi ảnh một hàng)
    - [x] (c) INSERT chuyển hàng đầu tiên của `orders_flat` sang thiết kế mới
    - [x] Kiểm chứng: 3 URL ảnh nằm trên 3 hàng riêng của `post_images`; đổi email người bán chỉ cần 1 lệnh UPDATE trên 1 hàng
  - Nâng cao 1 (B) – Ràng buộc có điều kiện
    - [x] (a) Bảng `reviews` (order_id, reviewer_id, reviewee_id, stars, created_at): `stars` 1–5, mỗi đơn một đánh giá (QT6)
    - [x] (b) Unique index `one_active_order_per_post` trên `orders (post_id) WHERE status IN ('pending', 'confirmed')` (QT3)
    - [x] Kiểm chứng: đánh giá thứ hai cho cùng đơn bị từ chối; đơn pending thứ hai của cùng tin bị từ chối, chuyển đơn cũ sang cancelled thì tạo được đơn mới
  - Nâng cao 2 (B) – Chỉ mục và cách đo
    - [x] (a) `generate_series` chèn 30.000 tin đăng phân bổ trên các danh mục hiện có, chạy `ANALYZE posts`
    - [x] (b) `EXPLAIN ANALYZE` truy vấn lọc theo `category_id`, ghi lại đường truy cập
    - [x] (c) Tạo chỉ mục cho `category_id` rồi đo lại
    - [x] Kiểm chứng: đường truy cập chuyển từ Seq Scan sang Index Scan hoặc Bitmap Heap Scan, thời gian giảm rõ rệt
- [x] Chụp ảnh kết quả vào `bai1/anh/`
- [x] Push và dán link `bai1/` vào ô nộp bài

## Bài 2 (dữ liệu: `seed_truy_van.sql`, chỉ nạp một lần)

- [x] Nạp `seed_truy_van.sql` (file ở `bai2/seed_truy_van.sql`)
- [x] Kiến thức nền tảng
- [x] Kiến thức nâng cao (B)
- [x] Kiểm tra nhanh
- [x] Bài thực hành
- [x] Học cùng AI và tự đánh giá
- Bài tập (`bai2/bai2.sql`):
  - Cơ bản 1 – Màn hình tìm kiếm và phân trang (`posts`)
    - [x] (a) `available`, `category_id = 2`, giá 500.000–5.000.000, giá tăng dần
    - [x] (b) Tìm từ khóa trong tiêu đề, không phân biệt hoa thường
    - [x] (c) Tin chưa có mô tả (`IS NULL`)
    - [x] (d) Trang 3, `pageSize = 10`, tin `available`, mới nhất trước, thứ tự ổn định khi `created_at` trùng
    - [x] (e) Chạy tiếp trang 1 và trang 2 của truy vấn (d)
    - [x] Kiểm chứng: (a) 16 hàng, đúng khoảng giá; (c) 134 hàng, `= NULL` trả 0 hàng; (e) ba trang đúng 30 tin phân biệt
  - Cơ bản 2 – Bảng thống kê
    - [x] (a) Số tin đăng theo từng trạng thái
    - [x] (b) Doanh thu `SUM(amount)` đơn `completed` theo từng tháng
    - [x] (c) Danh mục có 70 tin đang bán
    - [x] (d) Điểm trung bình `stars` của từng người bán theo `reviewee_id`
    - [x] Kiểm chứng: (a) tổng các nhóm = 1.000; (b) 12 hàng; (c) 4 danh mục, trạng thái ở `WHERE`, điều kiện đếm ở `HAVING`; (d) 156 người bán
  - Nâng cao 1 (B) – Báo cáo bằng CTE và xếp hạng
    - [x] (a) `WITH seller_revenue`: doanh thu đơn `completed` theo người bán, ghép tên, lọc > 20 triệu, sắp giảm dần
    - [x] (b) Xếp hạng người bán theo `rating` giảm dần bằng cả `RANK()` và `ROW_NUMBER()` trong một truy vấn
    - [x] (c) 3 tin mới nhất mỗi danh mục bằng `ROW_NUMBER() OVER (PARTITION BY ...)`
    - [x] Kiểm chứng: (a) 81 người bán, chạy riêng `SELECT * FROM seller_revenue`; (b) 40 người `rating = 5.0` cùng hạng 1 ở `RANK()`, người kế tiếp hạng 41, `ROW_NUMBER()` đánh 1–40; (c) tối đa 24 hàng
  - Nâng cao 2 (B) – Viết lại correlated subquery
    - [x] (a) Chỉ ra vì sao subquery là correlated
    - [x] (b) Viết lại bằng `LEFT JOIN` + `GROUP BY`, cùng kết quả
    - [x] (c) So sánh hai phiên bản bằng `EXPLAIN ANALYZE`
    - [x] Kiểm chứng: hai phiên bản cùng 550 hàng, giá trị trùng khớp (dùng `COUNT(o.id)` chứ không phải `COUNT(*)`); bản cũ có `SubPlan` với `loops = 550`, bản mới một lần tổng hợp; thời gian giảm từ ~26 ms xuống dưới 1 ms
- [x] Chụp ảnh kết quả vào `bai2/anh/`
- [x] Push và dán link `bai2/` vào ô nộp bài

## Bài 3 (dữ liệu: `seed_truy_van.sql`, dùng lại)

- [x] Kiến thức nền tảng
- [x] Kiến thức nâng cao (B)
- [x] Kiểm tra nhanh
- [x] Bài thực hành
- [x] Học cùng AI và tự đánh giá
- Bài tập (`bai3/bai3.sql`):
  - Cơ bản 1 – Màn hình danh sách tin và lịch sử đơn hàng
    - [x] (a) Trang danh sách: 20 tin `available` mới nhất, kèm tiêu đề, giá, tên danh mục, tên người bán, rating (`posts` JOIN `categories` JOIN `users`)
    - [x] (b) Bỏ `LIMIT` và đếm số hàng
    - [x] (c) Lịch sử đơn của một người mua: mã đơn, trạng thái, số tiền, tiêu đề tin, tên danh mục, đơn mới nhất trước
    - [x] (d) Đối chiếu 2 hàng của (c) với dữ liệu gốc bằng truy vấn từng bảng theo `id`
    - [x] Kiểm chứng: (b) đúng 550 hàng (bằng tổng tin `available`), giải thích vì sao `INNER JOIN` không làm mất hàng nào
  - Cơ bản 2 – `LEFT JOIN` và vị trí điều kiện lọc
    - [x] (a) Toàn bộ tin kèm tổng số đơn của mỗi tin
    - [x] (b) Thêm cột số đơn `completed`, điều kiện trạng thái đặt trong `ON`
    - [x] (c) Phiên bản đặt điều kiện đó trong `WHERE`, so sánh số hàng hai phiên bản
    - [x] Kiểm chứng: (a) và (b) đủ 1.000 hàng, tin chưa có đơn nhận giá trị 0; (c) còn 350 hàng, giải thích cơ chế `LEFT JOIN` và vị trí điều kiện lọc
  - Nâng cao 1 – JOIN một bảng nhiều lần và anti-join
    - [x] (a) Trang đánh giá: 20 đánh giá mới nhất gồm số sao, nhận xét, tên người viết và người được đánh giá (`users` JOIN hai lần)
    - [x] (b) Tin `available` chưa từng có đơn: bằng `NOT EXISTS` và `LEFT JOIN ... IS NULL`
    - [x] (c) Người dùng chưa từng đặt đơn: `NOT EXISTS`, `LEFT JOIN ... IS NULL`, thêm `NOT IN`, giải thích 2–3 câu vì sao `NOT IN` đúng trên dữ liệu mẫu nhưng sai khi có `NULL`
    - [x] Kiểm chứng: (a) không hàng nào hai cột tên trùng nhau (QT1); (b) hai cách cùng 457 hàng, cùng tập id; (c) 9 người dùng, `NOT IN` cùng kết quả vì `orders.buyer_id` là `NOT NULL`
  - Nâng cao 2 – Nhân bản hàng khi tổng hợp trên JOIN 1-n
    - [x] (a) Phiên bản JOIN trực tiếp `users` → `posts` → `orders` rồi `COUNT(p.id)`, quan sát số tin bị đếm sai
    - [x] (b) Sửa bằng `COUNT(DISTINCT p.id)` hoặc bằng CTE tổng hợp từng quan hệ trước khi ghép
    - [x] Kiểm chứng: số tin ở (b) khớp `SELECT COUNT(*) FROM posts WHERE seller_id = ...`; chỉ ra chênh lệch cụ thể của (a) trên cùng người bán (51 người bán bị lệch, ví dụ `id = 3`: (a) cho 7 tin, thật chỉ 5)
- [x] Chụp ảnh kết quả vào `bai3/anh/`
- [x] Push và dán link `bai3/` vào ô nộp bài

## Bài 4 (dữ liệu: `seed_truy_van.sql`, dùng lại)

- [x] Kiến thức nền tảng
- [x] Kiến thức nâng cao (B)
- [x] Kiểm tra nhanh
- [x] Bài thực hành
- [x] Học cùng AI và tự đánh giá
- Bài tập (`bai4/bai4.sql`):
  - Cơ bản 1 – Thao tác ghi với `RETURNING`
    - [x] (a) `INSERT` một tin đăng mới, dùng `RETURNING` lấy `id` và `created_at`
    - [x] (b) `UPDATE` hạ giá tin đó 10%
    - [x] (c) `DELETE` chính tin đó, dùng `RETURNING` xác nhận hàng đã xóa
    - [x] Kiểm chứng: trước (b) và (c) chạy `SELECT` với đúng điều kiện `WHERE` để xác nhận chỉ một hàng bị tác động; thử `DELETE` tin đã có đơn (ví dụ `id = 99`) và đọc thông báo lỗi khóa ngoại
  - Cơ bản 2 – Transaction cho nghiệp vụ nhiều bước
    - [x] (a) Transaction hoàn tất đơn `id = 61`: đơn → `completed`, tin tương ứng → `sold` (hiện đơn `confirmed`, tin `reserved`)
    - [x] (b) Phiên bản có một lệnh sai, dùng `ROLLBACK` hủy toàn bộ
    - [x] (c) Ba nghiệp vụ: đổi tiêu đề tin; hủy đơn (đơn → `cancelled`, tin → `available`); ghi đánh giá mới — xác định nghiệp vụ nào cần transaction, giải thích từng câu
    - [x] (d) Transaction cho nghiệp vụ hủy đơn
    - [x] Kiểm chứng: sau `COMMIT` ở (a) cả đơn và tin đều đổi trạng thái; sau `ROLLBACK` ở (b) `SELECT` thấy không bản ghi nào thay đổi
  - Nâng cao 1 (B) – Hai phiên song song: lost update và khóa hàng (đề ghi là Bài 3; mở hai phiên psql dùng chung cho cả ba yêu cầu)
    - [x] (a) Tái hiện lost update: chọn tin giá trên 1 triệu, hai phiên cùng `BEGIN`, cùng đọc `price`, mỗi phiên `UPDATE` về giá trị đã tự tính rồi `COMMIT`; viết lại bằng `UPDATE ... SET price = price - ...`
    - [x] (b) Tin `available` chưa có đơn (ví dụ `id = 500`): hai phiên cùng chạy nghiệp vụ đặt mua có `SELECT ... FOR UPDATE`
    - [x] (c) Đặt lại trạng thái ban đầu, chạy lại (b) không dùng `FOR UPDATE`
    - [x] Kiểm chứng: (a) giá cuối chỉ giảm một lần, bản `price = price - ...` không mất cập nhật, giải thích vì sao; (b) chỉ một phiên tạo được đơn, phiên còn lại `INSERT 0 0`; (c) phiên thứ hai nhận lỗi `duplicate key value violates unique constraint "one_active_order_per_post"` và `COMMIT` của nó thành `ROLLBACK`, nêu khác biệt giữa hai cách về phía ứng dụng
  - Nâng cao 2 (B) – Tái hiện và phòng tránh deadlock (đề ghi là Bài 4)
    - [x] (a) Hai phiên: phiên 1 `UPDATE` tin A rồi tin B; phiên 2 `UPDATE` tin B rồi tin A, mỗi lệnh cách nhau để kịp đan xen
    - [x] (b) Viết lại kịch bản để cả hai phiên cập nhật hai tin theo cùng thứ tự `id` tăng dần
    - [x] Kiểm chứng: (a) PostgreSQL báo `deadlock detected`, hủy một phiên, phiên còn lại chạy tiếp; (b) không còn deadlock, giải thích 2–3 câu vì sao thứ tự thống nhất loại bỏ vòng chờ
- [x] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [x] Chụp ảnh kết quả vào `bai4/anh/`
- [x] Push và dán link `bai4/` vào ô nộp bài

## Bài 5 (dữ liệu: `seed_hieu_nang.sql`)

- [x] Nạp `seed_hieu_nang.sql`
- [x] Kiến thức nền tảng
- [x] Kiến thức nâng cao (B)
- [x] Kiểm tra nhanh
- [x] Bài thực hành
- [x] Học cùng AI và tự đánh giá
- Bài tập (`bai5/bai5.sql`):
  - Cơ bản 1 – Đọc `EXPLAIN`, thêm chỉ mục và đo lại (đề ghi là Bài 1)
    - [x] (a) `EXPLAIN` truy vấn lọc `posts` theo `seller_id = 555`, `category_id = 3`, `id = 12345`; ghi loại scan, `cost`, `rows`
    - [x] (b) Tạo chỉ mục cho `seller_id`, chạy lại truy vấn đầu và so sánh
    - [x] (c) Tạo chỉ mục cho `category_id`, chạy lại truy vấn thứ hai và so sánh
    - [x] (d) Giải thích 2–3 câu vì sao mức cải thiện của hai chỉ mục chênh nhau nhiều
    - [x] Kiểm chứng: (a) truy vấn theo `id` dùng Index Scan ngay từ đầu (giải thích vì sao), hai truy vấn còn lại Seq Scan; (b) chuyển sang dùng chỉ mục, thời gian giảm khoảng 70 lần; (c) cũng dùng chỉ mục nhưng chỉ nhanh hơn khoảng 2 lần vì mỗi danh mục chiếm ~25.000 trong 200.000 hàng
  - Cơ bản 2 – Chỉ mục cho trang "tin đăng của tôi" (đề ghi là Bài 2)
    - [x] (a) `EXPLAIN ANALYZE` truy vấn lọc `seller_id`, sắp xếp `created_at DESC`, lấy 20 tin, với chỉ mục hiện có; tìm bước `Sort`
    - [x] (b) Đề xuất và tạo chỉ mục phù hợp cho cả điều kiện lọc lẫn thứ tự sắp xếp, rồi đo lại
    - [x] (c) Nêu 1–2 câu về đánh đổi khi thêm chỉ mục này, xét thao tác đăng tin mới
    - [x] Kiểm chứng: sau khi tạo chỉ mục đúng, kế hoạch không còn bước sắp xếp riêng (không còn nút `Sort`), dữ liệu lấy theo đúng thứ tự từ chỉ mục
  - Nâng cao 1 (B) – Composite index và covering index (đề ghi là Bài 3)
    - [x] (a) Tạo `INDEX (seller_id, status)`, kiểm bằng `EXPLAIN` ba truy vấn: lọc cả hai cột, chỉ lọc `seller_id`, chỉ lọc `status`
    - [x] (b) Truy vấn chỉ lấy `seller_id, price`: tạo chỉ mục `(seller_id) INCLUDE (price)`, chạy `VACUUM posts`, xác nhận kế hoạch; thử bỏ bước `VACUUM` để quan sát
    - [x] Kiểm chứng: (a) hai truy vấn đầu dùng được chỉ mục, truy vấn chỉ lọc `status` rơi về Seq Scan; (b) Index Only Scan với `Heap Fetches: 0`; khi chưa `VACUUM` (visibility map chưa cập nhật) kế hoạch vẫn là Bitmap Heap Scan dù chỉ mục đã đủ cột
  - Nâng cao 2 (B) – Hai vấn đề sinh từ tầng ứng dụng (đề ghi là Bài 4)
    - [x] (a) N+1: chỉ ra tổng số truy vấn gửi tới database, viết một truy vấn SQL thay thế vòng lặp, mô tả câu vấn đề này xuất hiện thế nào khi dùng ORM ở học phần NestJS
    - [x] (b) Keyset pagination: tạo chỉ mục `(created_at DESC, id DESC)`, đo `EXPLAIN ANALYZE` cho `LIMIT 20 OFFSET 100000`, lấy mốc `(created_at, id)` của hàng cuối trang đó, viết bản keyset và đo lại
    - [x] Kiểm chứng: (a) số truy vấn giảm từ 21 xuống 1, truy vấn thay thế trả đủ 20 tin kèm tên người bán; (b) bản `OFFSET` mất khoảng 68 ms còn bản keyset khoảng 0,2 ms, nêu được đánh đổi của keyset
- [x] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [x] Chụp ảnh kết quả vào `bai5/anh/`
- [x] Push và dán link `bai5/` vào ô nộp bài

## Ghi chú trong quá trình học

<!-- Ghi lại lỗi hay gặp, điều mới học được, câu hỏi cần hỏi Trainer -->

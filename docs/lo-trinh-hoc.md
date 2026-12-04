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
- [ ] Push và dán link `bai1/` vào ô nộp bài

## Bài 2 (dữ liệu: `seed_truy_van.sql`, chỉ nạp một lần)

- [ ] Nạp `seed_truy_van.sql`
- [ ] Kiến thức nền tảng
- [ ] Kiến thức nâng cao (B)
- [ ] Kiểm tra nhanh
- [ ] Bài thực hành
- [ ] Học cùng AI và tự đánh giá
- [ ] Bài tập: Cơ bản 1 · Cơ bản 2 · Nâng cao 1 (B) · Nâng cao 2 (B)
- [ ] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [ ] Chụp ảnh kết quả vào `bai2/anh/`
- [ ] Push và dán link `bai2/` vào ô nộp bài

## Bài 3 (dữ liệu: `seed_truy_van.sql`, dùng lại)

- [ ] Kiến thức nền tảng
- [ ] Kiến thức nâng cao (B)
- [ ] Kiểm tra nhanh
- [ ] Bài thực hành
- [ ] Học cùng AI và tự đánh giá
- [ ] Bài tập: Cơ bản 1 · Cơ bản 2 · Nâng cao 1 (B) · Nâng cao 2 (B)
- [ ] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [ ] Chụp ảnh kết quả vào `bai3/anh/`
- [ ] Push và dán link `bai3/` vào ô nộp bài

## Bài 4 (dữ liệu: `seed_truy_van.sql`, dùng lại)

- [ ] Kiến thức nền tảng
- [ ] Kiến thức nâng cao (B)
- [ ] Kiểm tra nhanh
- [ ] Bài thực hành
- [ ] Học cùng AI và tự đánh giá
- [ ] Bài tập: Cơ bản 1 · Cơ bản 2 · Nâng cao 1 (B) · Nâng cao 2 (B)
- [ ] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [ ] Chụp ảnh kết quả vào `bai4/anh/`
- [ ] Push và dán link `bai4/` vào ô nộp bài

## Bài 5 (dữ liệu: `seed_hieu_nang.sql`)

- [ ] Nạp `seed_hieu_nang.sql`
- [ ] Kiến thức nền tảng
- [ ] Kiến thức nâng cao (B)
- [ ] Kiểm tra nhanh
- [ ] Bài thực hành
- [ ] Học cùng AI và tự đánh giá
- [ ] Bài tập: Cơ bản 1 · Cơ bản 2 · Nâng cao 1 (B) · Nâng cao 2 (B)
- [ ] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [ ] Chụp ảnh kết quả vào `bai5/anh/`
- [ ] Push và dán link `bai5/` vào ô nộp bài

## Ghi chú trong quá trình học

<!-- Ghi lại lỗi hay gặp, điều mới học được, câu hỏi cần hỏi Trainer -->

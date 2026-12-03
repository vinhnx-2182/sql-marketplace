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

- [ ] Kiến thức nền tảng
- [ ] Kiến thức nâng cao (B)
- [ ] Kiểm tra nhanh
- [ ] Bài thực hành
- [ ] Học cùng AI và tự đánh giá
- Bài tập (`bai1/bai1.sql`):
  - [ ] Bước 1 – Bảng `users`, `categories`
  - [ ] Bước 2 – Bảng `posts`
  - [ ] Bước 3 – Bảng `orders`
  - [ ] Bước 4 – Bảng `reviews`
  - [ ] Bước 5 – Nâng cao: quy tắc 3, thử bằng dữ liệu sai
  - [ ] Cơ bản 1
  - [ ] Cơ bản 2
  - [ ] Nâng cao 1 (B)
  - [ ] Nâng cao 2 (B)
- [ ] Đối chiếu đúng con số trong Yêu cầu kiểm chứng
- [ ] Chụp ảnh kết quả vào `bai1/anh/`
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

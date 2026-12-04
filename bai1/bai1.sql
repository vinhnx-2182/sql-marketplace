-- Xóa bảng cũ để chạy lại file nhiều lần. Bảng con xóa trước bảng cha:
-- reviews trỏ tới orders; orders, post_images trỏ tới posts; posts trỏ tới users, categories.
DROP TABLE IF EXISTS reviews;
DROP TABLE IF EXISTS orders;
DROP TABLE IF EXISTS post_images;
DROP TABLE IF EXISTS posts;
DROP TABLE IF EXISTS categories;
DROP TABLE IF EXISTS users;
DROP TABLE IF EXISTS orders_flat;

-- =====================================================================
-- Bài 1 – Cơ bản 1: Ba bảng cốt lõi và ràng buộc
-- =====================================================================

-- ---------------------------------------------------------------------
-- (a) Tạo bảng: bảng cha (users, categories) trước, bảng con (posts) sau
-- ---------------------------------------------------------------------

CREATE TABLE users (
  id     INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name   VARCHAR(100) NOT NULL,
  email  VARCHAR(255) NOT NULL UNIQUE,
  rating NUMERIC(3, 2) NOT NULL DEFAULT 0
);

CREATE TABLE categories (
  id   INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  slug VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE posts (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title       VARCHAR(200) NOT NULL CHECK (btrim(title) <> ''),
  price       BIGINT NOT NULL CHECK (price > 0),
  status      VARCHAR(20) NOT NULL DEFAULT 'available'
              CHECK (status IN ('available', 'reserved', 'sold')),
  seller_id   INTEGER NOT NULL REFERENCES users (id),
  category_id INTEGER NOT NULL REFERENCES categories (id),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now()
);

-- ---------------------------------------------------------------------
-- (b) Dữ liệu mẫu: 2 người dùng, 8 danh mục, 3 tin đăng
-- ---------------------------------------------------------------------

INSERT INTO users (name, email, rating) VALUES
  ('Nguyễn Văn An', 'an@example.com',   4.50),
  ('Trần Thị Bình', 'binh@example.com', 3.75);

INSERT INTO categories (name, slug) VALUES
  ('Xe cộ',       'xe-co'),
  ('Đồ điện tử',  'do-dien-tu'),
  ('Nội thất',    'noi-that'),
  ('Sách',        'sach'),
  ('Thời trang',  'thoi-trang'),
  ('Đồ gia dụng', 'do-gia-dung'),
  ('Thể thao',    'the-thao'),
  ('Mẹ và bé',    'me-va-be');

-- Bảng vừa tạo lại nên id bắt đầu từ 1: user 1 = An, user 2 = Bình;
-- category 1 = Xe cộ, 2 = Đồ điện tử, 4 = Sách.
INSERT INTO posts (title, price, seller_id, category_id) VALUES
  ('iPhone 12 Pro 128GB',         9500000, 1, 2),
  ('Xe Honda Wave Alpha 2019',   12000000, 2, 1),
  ('Bộ sách Harry Potter 7 tập',   650000, 1, 4);

-- ---------------------------------------------------------------------
-- (c) Sửa bảng sau khi đã có dữ liệu
-- ---------------------------------------------------------------------

ALTER TABLE posts ADD COLUMN description TEXT;

ALTER TABLE users
  ADD CONSTRAINT users_rating_check CHECK (rating BETWEEN 0 AND 5);

-- ---------------------------------------------------------------------
-- Kiểm chứng: chạy riêng từng lệnh trong psql, cả 4 lệnh phải bị từ chối
-- ---------------------------------------------------------------------
-- 1. Trùng email        → users_email_key
-- INSERT INTO users (name, email) VALUES ('An giả mạo', 'an@example.com');
--
-- 2. Giá âm             → posts_price_check
-- INSERT INTO posts (title, price, seller_id, category_id) VALUES ('Tin giá âm', -5000, 1, 1);
--
-- 3. Người bán không có → posts_seller_id_fkey
-- INSERT INTO posts (title, price, seller_id, category_id) VALUES ('Tin người bán ma', 100000, 999, 1);
--
-- 4. Điểm uy tín 7      → users_rating_check
-- INSERT INTO users (name, email, rating) VALUES ('Điểm ảo', 'ao@example.com', 7);

-- =====================================================================
-- Bài 1 – Cơ bản 2: Sửa thiết kế vi phạm chuẩn hóa
-- =====================================================================

-- Bảng chưa chuẩn hóa theo đề, kèm 2 hàng mẫu của cùng một người bán
CREATE TABLE orders_flat (
  id           BIGSERIAL PRIMARY KEY,
  post_title   VARCHAR(200),
  seller_name  VARCHAR(100),
  seller_email VARCHAR(255),
  image_urls   TEXT,          -- 'a.jpg, b.jpg, c.jpg'
  status       VARCHAR(20)
);

INSERT INTO orders_flat (post_title, seller_name, seller_email, image_urls, status) VALUES
  ('Máy ảnh Canon EOS 700D',    'Lê Văn Cường', 'cuong@example.com', 'a.jpg, b.jpg, c.jpg', 'pending'),
  ('Ống kính Canon 50mm f/1.8', 'Lê Văn Cường', 'cuong@example.com', 'd.jpg, e.jpg',        'completed');

-- ---------------------------------------------------------------------
-- (a) Hai vấn đề của orders_flat
-- ---------------------------------------------------------------------
-- Vấn đề 1: image_urls nhét nhiều giá trị vào một ô (vi phạm 1NF – giá trị phải nguyên tố).
--   Hậu quả: muốn tìm tin có ảnh 'b.jpg' hay xóa riêng ảnh 'b.jpg' phải cắt/ghép chuỗi
--   (LIKE '%b.jpg%' còn khớp nhầm 'bb.jpg'); không đặt được ràng buộc NOT NULL/UNIQUE
--   cho từng ảnh; gõ thiếu một dấu phẩy là hỏng cả danh sách.
--
-- Vấn đề 2: thông tin người bán (seller_name, seller_email) và tin (post_title) lặp lại
--   ở mọi đơn. Chúng phụ thuộc vào người bán/tin chứ không phụ thuộc vào đơn (vi phạm 3NF).
--   Hậu quả: người bán đổi email phải UPDATE mọi hàng của họ, sót một hàng là hai email
--   mâu thuẫn (bất thường khi cập nhật); xóa đơn cuối cùng của một người bán là mất luôn
--   thông tin người bán đó (bất thường khi xóa).

-- ---------------------------------------------------------------------
-- (b) Thiết kế thay thế: người bán ở users, tin ở posts (đã có từ Cơ bản 1),
--     mỗi ảnh một hàng ở post_images, đơn ở orders chỉ giữ khóa ngoại
-- ---------------------------------------------------------------------

CREATE TABLE orders (
  id         INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  post_id    INTEGER NOT NULL REFERENCES posts (id),
  buyer_id   INTEGER NOT NULL REFERENCES users (id),
  amount     BIGINT NOT NULL CHECK (amount > 0),
  status     VARCHAR(20) NOT NULL DEFAULT 'pending'
             CHECK (status IN ('pending', 'confirmed', 'completed', 'cancelled')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE TABLE post_images (
  id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  post_id  INTEGER NOT NULL REFERENCES posts (id) ON DELETE CASCADE,
  url      VARCHAR(500) NOT NULL,
  position SMALLINT NOT NULL CHECK (position > 0),
  UNIQUE (post_id, position)
);

-- ---------------------------------------------------------------------
-- (c) Đưa hàng đầu tiên của orders_flat sang thiết kế mới
-- ---------------------------------------------------------------------
-- orders_flat không có giá tin, người mua, số tiền nên giả định:
--   giá tin 5.500.000đ, danh mục Đồ điện tử, người mua là Trần Thị Bình,
--   amount = giá tin lúc đặt mua (theo từ điển dữ liệu).
-- Tìm id bằng truy vấn con theo email/slug/title thay vì ghi số cứng,
-- vì id tự tăng có thể bị nhảy số (INSERT lỗi vẫn tiêu một số).

-- 1. Người bán -> users (chỉ lưu một lần)
INSERT INTO users (name, email) VALUES ('Lê Văn Cường', 'cuong@example.com');

-- 2. Tin đăng -> posts. Đơn đang pending nên tin ở trạng thái reserved (luồng nghiệp vụ bước 3).
INSERT INTO posts (title, price, status, seller_id, category_id) VALUES (
  'Máy ảnh Canon EOS 700D',
  5500000,
  'reserved',
  (SELECT id FROM users WHERE email = 'cuong@example.com'),
  (SELECT id FROM categories WHERE slug = 'do-dien-tu')
);

-- 3. Chuỗi 'a.jpg, b.jpg, c.jpg' -> 3 hàng post_images, giữ thứ tự ảnh
INSERT INTO post_images (post_id, url, position) VALUES
  ((SELECT id FROM posts WHERE title = 'Máy ảnh Canon EOS 700D'), 'a.jpg', 1),
  ((SELECT id FROM posts WHERE title = 'Máy ảnh Canon EOS 700D'), 'b.jpg', 2),
  ((SELECT id FROM posts WHERE title = 'Máy ảnh Canon EOS 700D'), 'c.jpg', 3);

-- 4. Đơn -> orders. amount lấy đúng giá tin nên dùng INSERT ... SELECT.
INSERT INTO orders (post_id, buyer_id, amount, status)
SELECT p.id,
       (SELECT id FROM users WHERE email = 'binh@example.com'),
       p.price,
       'pending'
FROM posts p
WHERE p.title = 'Máy ảnh Canon EOS 700D';

-- ---------------------------------------------------------------------
-- Kiểm chứng: chạy riêng trong psql
-- ---------------------------------------------------------------------
-- 1. Ba URL ảnh nằm trên ba hàng riêng:
-- SELECT pi.id, p.title, pi.url, pi.position
-- FROM post_images pi JOIN posts p ON p.id = pi.post_id
-- ORDER BY pi.position;
--
-- 2. Thiết kế cũ: đổi email người bán phải sửa mọi hàng (psql in UPDATE 2):
-- UPDATE orders_flat SET seller_email = 'cuong.le@example.com' WHERE seller_email = 'cuong@example.com';
--
-- 3. Thiết kế mới: chỉ 1 lệnh UPDATE trên 1 hàng (psql in UPDATE 1):
-- UPDATE users SET email = 'cuong.le@example.com' WHERE email = 'cuong@example.com';
--
-- 4. Đơn tự thấy email mới vì email chỉ lưu ở một chỗ:
-- SELECT o.id AS order_id, p.title, u.name AS seller, u.email AS seller_email, o.amount, o.status
-- FROM orders o
-- JOIN posts p ON p.id = o.post_id
-- JOIN users u ON u.id = p.seller_id;

-- =====================================================================
-- Bài 1 – Nâng cao 1: Ràng buộc có điều kiện
-- =====================================================================

-- ---------------------------------------------------------------------
-- (a) Bảng reviews: stars 1–5, mỗi đơn chỉ một đánh giá (QT6)
-- ---------------------------------------------------------------------
CREATE TABLE reviews (
  id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  order_id    INTEGER NOT NULL UNIQUE REFERENCES orders (id),
  reviewer_id INTEGER NOT NULL REFERENCES users (id),
  reviewee_id INTEGER NOT NULL REFERENCES users (id),
  stars       SMALLINT NOT NULL CHECK (stars BETWEEN 1 AND 5),
  created_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT reviews_not_self_check CHECK (reviewer_id <> reviewee_id)
);

-- ---------------------------------------------------------------------
-- (b) QT3: mỗi tin tối đa một đơn chưa kết thúc (pending/confirmed).
--     Unique index có điều kiện: chỉ các hàng thỏa WHERE mới bị xét trùng post_id,
--     nên đơn cancelled/completed của cùng tin thì có bao nhiêu cũng được.
-- ---------------------------------------------------------------------
CREATE UNIQUE INDEX one_active_order_per_post
  ON orders (post_id)
  WHERE status IN ('pending', 'confirmed');

-- Dữ liệu cho phần kiểm chứng: Bình đã mua xong iPhone của An
-- (đơn completed, tin sold) và đánh giá An 5 sao.
UPDATE posts SET status = 'sold' WHERE title = 'iPhone 12 Pro 128GB';

INSERT INTO orders (post_id, buyer_id, amount, status)
SELECT p.id, (SELECT id FROM users WHERE email = 'binh@example.com'), p.price, 'completed'
FROM posts p
WHERE p.title = 'iPhone 12 Pro 128GB';

INSERT INTO reviews (order_id, reviewer_id, reviewee_id, stars)
SELECT o.id, o.buyer_id, p.seller_id, 5
FROM orders o
JOIN posts p ON p.id = o.post_id
WHERE p.title = 'iPhone 12 Pro 128GB' AND o.status = 'completed';

-- ---------------------------------------------------------------------
-- Kiểm chứng: chạy riêng trong psql, theo thứ tự
-- ---------------------------------------------------------------------
-- 1. Đánh giá thứ hai cho cùng một đơn → bị từ chối (reviews_order_id_key):
-- INSERT INTO reviews (order_id, reviewer_id, reviewee_id, stars)
-- SELECT order_id, reviewer_id, reviewee_id, 1 FROM reviews;
--
-- 2. Đơn pending thứ hai cho tin "Máy ảnh Canon EOS 700D" (đã có đơn pending của Bình)
--    → bị từ chối (one_active_order_per_post):
-- INSERT INTO orders (post_id, buyer_id, amount)
-- SELECT p.id, (SELECT id FROM users WHERE email = 'an@example.com'), p.price
-- FROM posts p WHERE p.title = 'Máy ảnh Canon EOS 700D';
--
-- 3. Hủy đơn cũ:
-- UPDATE orders SET status = 'cancelled'
-- WHERE post_id = (SELECT id FROM posts WHERE title = 'Máy ảnh Canon EOS 700D')
--   AND status = 'pending';
--
-- 4. Chạy lại đúng lệnh ở bước 2 → lần này thành công (INSERT 0 1).
--
-- 5. Xem các đơn của tin đó: một cancelled, một pending.
-- SELECT o.id, p.title, o.buyer_id, o.status
-- FROM orders o JOIN posts p ON p.id = o.post_id
-- WHERE p.title = 'Máy ảnh Canon EOS 700D' ORDER BY o.id;

-- =====================================================================
-- Bài 1 – Nâng cao 2: Chỉ mục và cách đo
-- =====================================================================

-- ---------------------------------------------------------------------
-- (a) Chèn 30.000 tin đăng, chia đều cho các người dùng và danh mục hiện có.
--     array_agg gom id hiện có thành mảng; g % độ dài mảng xoay vòng qua từng id
--     (mảng trong PostgreSQL đánh số từ 1 nên cộng 1).
--     Giá tính từ g để lần chạy nào cũng ra cùng dữ liệu, luôn > 0.
-- ---------------------------------------------------------------------
INSERT INTO posts (title, price, seller_id, category_id)
SELECT 'Tin thử nghiệm #' || g,
       100000 + (g * 7919) % 20000000,
       u.ids[1 + g % array_length(u.ids, 1)],
       c.ids[1 + g % array_length(c.ids, 1)]
FROM generate_series(1, 30000) AS g,
     (SELECT array_agg(id ORDER BY id) AS ids FROM users) AS u,
     (SELECT array_agg(id ORDER BY id) AS ids FROM categories) AS c;

-- Cập nhật thống kê để planner biết bảng giờ có ~30.000 hàng và mỗi danh mục chiếm bao nhiêu.
ANALYZE posts;

-- ---------------------------------------------------------------------
-- (b) Đo khi CHƯA có chỉ mục. category_id = 8 là "Mẹ và bé" (~3.750 hàng, 12,5%).
--     Kỳ vọng: Seq Scan – đọc hết bảng rồi lọc từng hàng.
-- ---------------------------------------------------------------------
EXPLAIN ANALYZE SELECT * FROM posts WHERE category_id = 8;

-- ---------------------------------------------------------------------
-- (c) Tạo chỉ mục rồi đo lại.
--     Kỳ vọng: Bitmap Heap Scan – tra chỉ mục lấy vị trí các hàng khớp,
--     rồi chỉ đọc những hàng đó; thời gian giảm.
-- ---------------------------------------------------------------------
CREATE INDEX idx_posts_category_id ON posts (category_id);

EXPLAIN ANALYZE SELECT * FROM posts WHERE category_id = 8;

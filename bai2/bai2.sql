-- Bài 2 – Truy vấn dữ liệu (dữ liệu: seed_truy_van.sql)

-- ============================================================
-- Cơ bản 1 – Màn hình tìm kiếm và phân trang (bảng posts)
-- ============================================================

-- (a) Tin available, category_id = 2, giá 500.000–5.000.000, giá tăng dần.
-- BETWEEN gồm cả hai đầu mút. Mong đợi: 16 hàng.
SELECT id, title, price, status, category_id
FROM posts
WHERE status = 'available'
  AND category_id = 2
  AND price BETWEEN 500000 AND 5000000
ORDER BY price ASC;

-- (b) Tìm theo từ khóa trong tiêu đề, không phân biệt hoa thường.
-- ILIKE = LIKE không phân biệt hoa thường (riêng PostgreSQL); %...% khớp ở bất kỳ vị trí nào.
SELECT id, title, price
FROM posts
WHERE title ILIKE '%xe đạp%'
ORDER BY id;

-- (c) Tin chưa có mô tả. Mong đợi: 134 hàng.
-- Dùng IS NULL, không dùng "= NULL": NULL là "không biết", so sánh bằng với NULL
-- cho kết quả NULL (không phải TRUE) nên WHERE loại hết hàng => 0 hàng.
SELECT id, title, description
FROM posts
WHERE description IS NULL
ORDER BY id;

-- (d) Trang 3, pageSize = 10, tin available, mới nhất trước.
-- OFFSET = (3 - 1) * 10 = 20. created_at có thể trùng nên thêm id DESC làm tiêu chí phụ
-- để thứ tự luôn xác định (không bị lặp/sót tin giữa các trang).
SELECT id, title, price, created_at
FROM posts
WHERE status = 'available'
ORDER BY created_at DESC, id DESC
LIMIT 10 OFFSET 20;

-- (e) Trang 1 và trang 2 của cùng truy vấn (d): chỉ đổi OFFSET (0 và 10).
SELECT id, title, price, created_at
FROM posts
WHERE status = 'available'
ORDER BY created_at DESC, id DESC
LIMIT 10 OFFSET 0;

SELECT id, title, price, created_at
FROM posts
WHERE status = 'available'
ORDER BY created_at DESC, id DESC
LIMIT 10 OFFSET 10;

-- ---- Kiểm chứng ----
-- (a) đếm + khoảng giá thực tế: mong đợi 16 | >= 500000 | <= 5000000
SELECT count(*), min(price), max(price)
FROM posts
WHERE status = 'available' AND category_id = 2 AND price BETWEEN 500000 AND 5000000;

-- (c) IS NULL → 134; "= NULL" → 0
SELECT count(*) AS is_null FROM posts WHERE description IS NULL;
SELECT count(*) AS equals_null FROM posts WHERE description = NULL;

-- (e) gộp 3 trang (offset 0, 10, 20): mong đợi 30 tổng, 30 phân biệt
SELECT count(*) AS tong, count(DISTINCT id) AS phan_biet
FROM (
  (SELECT id FROM posts WHERE status = 'available' ORDER BY created_at DESC, id DESC LIMIT 10 OFFSET 0)
  UNION ALL
  (SELECT id FROM posts WHERE status = 'available' ORDER BY created_at DESC, id DESC LIMIT 10 OFFSET 10)
  UNION ALL
  (SELECT id FROM posts WHERE status = 'available' ORDER BY created_at DESC, id DESC LIMIT 10 OFFSET 20)
) t;

-- ============================================================
-- Cơ bản 2 – Bảng thống kê
-- ============================================================

-- (a) Số tin đăng theo từng trạng thái.
-- GROUP BY gom các hàng cùng status thành một nhóm, count(*) đếm số hàng mỗi nhóm.
SELECT status, count(*) AS so_tin
FROM posts
GROUP BY status
ORDER BY status;

-- (b) Doanh thu đơn completed theo từng tháng.
-- date_trunc('month', ...) đưa mọi thời điểm về đầu tháng để gom nhóm.
-- Tính theo created_at (tháng đặt đơn) → 12 tháng; WHERE lọc hàng TRƯỚC khi gom nhóm.
SELECT date_trunc('month', created_at)::date AS thang,
       SUM(amount) AS doanh_thu
FROM orders
WHERE status = 'completed'
GROUP BY date_trunc('month', created_at)
ORDER BY thang;

-- (c) Danh mục có HƠN 70 tin đang bán (available).
-- WHERE lọc từng hàng (trạng thái) trước khi gom nhóm; HAVING lọc nhóm sau khi đếm xong.
-- Không đặt count(*) trong WHERE được vì lúc đó chưa có nhóm nào để đếm.
-- Dùng "> 70" (không phải ">= 70") vì như vậy mới ra đúng 4 danh mục như đề;
-- Xe cộ có đúng 70 tin nên bị loại.
SELECT c.name AS danh_muc, count(*) AS so_tin
FROM posts p
JOIN categories c ON c.id = p.category_id
WHERE p.status = 'available'
GROUP BY c.id, c.name
HAVING count(*) > 70
ORDER BY so_tin DESC;

-- (d) Điểm trung bình stars của từng người bán (reviewee_id).
-- ROUND(..., 2) cho dễ đọc; AVG của INT trả NUMERIC nên làm tròn được trực tiếp.
SELECT reviewee_id, ROUND(AVG(stars), 2) AS diem_tb, count(*) AS so_danh_gia
FROM reviews
GROUP BY reviewee_id
ORDER BY reviewee_id;

-- ---- Kiểm chứng ----
-- (a) tổng các nhóm: mong đợi 1000 (bằng count(*) của posts)
SELECT SUM(so_tin) AS tong FROM (SELECT count(*) AS so_tin FROM posts GROUP BY status) t;
-- (b) số hàng: mong đợi 12
SELECT count(*) AS so_thang FROM (
  SELECT 1 FROM orders WHERE status = 'completed' GROUP BY date_trunc('month', created_at)
) t;
-- (d) số người bán: mong đợi 156
SELECT count(DISTINCT reviewee_id) AS so_nguoi_ban FROM reviews;

-- ============================================================
-- Nâng cao 1 (B) – Báo cáo bằng CTE và xếp hạng
-- ============================================================

-- (a) CTE seller_revenue: doanh thu đơn completed theo người bán.
-- CTE (WITH) đặt tên cho một truy vấn trung gian để truy vấn chính dùng lại như một bảng.
-- orders không có seller_id nên phải JOIN posts để biết người bán của đơn.
-- Mong đợi: 81 người bán.
WITH seller_revenue AS (
  SELECT p.seller_id, SUM(o.amount) AS revenue
  FROM orders o
  JOIN posts p ON p.id = o.post_id
  WHERE o.status = 'completed'
  GROUP BY p.seller_id
)
SELECT u.id, u.name, sr.revenue
FROM seller_revenue sr
JOIN users u ON u.id = sr.seller_id
WHERE sr.revenue > 20000000
ORDER BY sr.revenue DESC;

-- Kiểm tra kết quả trung gian của CTE (chạy riêng phần bên trong, không lọc > 20 triệu).
SELECT p.seller_id, SUM(o.amount) AS revenue
FROM orders o
JOIN posts p ON p.id = o.post_id
WHERE o.status = 'completed'
GROUP BY p.seller_id
ORDER BY revenue DESC
LIMIT 5;

-- (b) Xếp hạng theo rating giảm dần, dùng cả RANK() và ROW_NUMBER().
-- RANK(): đồng hạng thì cùng số, hạng kế tiếp nhảy cóc (40 người 5.0 đều hạng 1, người kế tiếp hạng 41).
-- ROW_NUMBER(): luôn đánh 1,2,3... liên tục, không đồng hạng. Thêm id vào ORDER BY của nó
-- để thứ tự giữa những người cùng rating cố định, không đổi giữa các lần chạy.
SELECT id, name, rating,
       RANK()       OVER (ORDER BY rating DESC)       AS rank_no,
       ROW_NUMBER() OVER (ORDER BY rating DESC, id)   AS row_no
FROM users
ORDER BY rating DESC, id;

-- (c) 3 tin mới nhất của mỗi danh mục.
-- PARTITION BY category_id: đánh số lại từ 1 cho từng danh mục.
-- Window function không dùng trực tiếp trong WHERE được, nên bọc trong CTE rồi lọc rn <= 3.
-- Mong đợi: tối đa 24 hàng (8 danh mục x 3).
WITH ranked AS (
  SELECT id, title, category_id, created_at,
         ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY created_at DESC, id DESC) AS rn
  FROM posts
)
SELECT category_id, rn, id, title, created_at
FROM ranked
WHERE rn <= 3
ORDER BY category_id, rn;

-- ---- Kiểm chứng ----
-- (a) mong đợi 81
WITH seller_revenue AS (
  SELECT p.seller_id, SUM(o.amount) AS revenue
  FROM orders o JOIN posts p ON p.id = o.post_id
  WHERE o.status = 'completed' GROUP BY p.seller_id
)
SELECT count(*) AS so_nguoi_ban FROM seller_revenue WHERE revenue > 20000000;

-- (b) 40 người rating 5.0: RANK cùng hạng 1, ROW_NUMBER chạy 1..40; người kế tiếp: RANK 41
SELECT rating, count(*) AS so_nguoi, min(rank_no) AS rank_min, max(rank_no) AS rank_max,
       min(row_no) AS row_min, max(row_no) AS row_max
FROM (
  SELECT rating,
         RANK()       OVER (ORDER BY rating DESC)     AS rank_no,
         ROW_NUMBER() OVER (ORDER BY rating DESC, id) AS row_no
  FROM users
) t
GROUP BY rating
ORDER BY rating DESC
LIMIT 2;

-- (c) mong đợi 24
WITH ranked AS (
  SELECT ROW_NUMBER() OVER (PARTITION BY category_id ORDER BY created_at DESC, id DESC) AS rn
  FROM posts
)
SELECT count(*) AS so_hang FROM ranked WHERE rn <= 3;

-- ============================================================
-- Nâng cao 2 (B) – Viết lại correlated subquery
-- ============================================================

-- Truy vấn gốc (dùng cho (a) và (c)):
-- SELECT p.id, p.title,
--        (SELECT COUNT(*)        FROM orders o WHERE o.post_id = p.id) AS order_count,
--        (SELECT MAX(o.created_at) FROM orders o WHERE o.post_id = p.id) AS last_order_at
-- FROM posts p
-- WHERE p.status = 'available';

-- (a) Vì sao là correlated: cả hai subquery tham chiếu p.id của truy vấn ngoài
-- (o.post_id = p.id), nên không chạy độc lập được; PostgreSQL phải chạy lại
-- subquery cho từng hàng p (550 tin => 550 lần x 2 subquery).

-- (b) Viết lại bằng LEFT JOIN + GROUP BY: gom orders một lần rồi nối.
-- LEFT JOIN giữ cả tin chưa có đơn nào (khi đó cột của o là NULL).
-- Phải dùng COUNT(o.id): COUNT(*) đếm cả hàng "trống" do LEFT JOIN sinh ra nên tin
-- không có đơn sẽ ra 1 thay vì 0; COUNT(o.id) bỏ qua NULL nên ra 0 đúng như bản gốc.
SELECT p.id, p.title,
       COUNT(o.id)       AS order_count,
       MAX(o.created_at) AS last_order_at
FROM posts p
LEFT JOIN orders o ON o.post_id = p.id
WHERE p.status = 'available'
GROUP BY p.id, p.title;

-- (c) So sánh bằng EXPLAIN ANALYZE.
EXPLAIN ANALYZE
SELECT p.id, p.title,
       (SELECT COUNT(*) FROM orders o WHERE o.post_id = p.id) AS order_count,
       (SELECT MAX(o.created_at) FROM orders o WHERE o.post_id = p.id) AS last_order_at
FROM posts p
WHERE p.status = 'available';

EXPLAIN ANALYZE
SELECT p.id, p.title,
       COUNT(o.id)       AS order_count,
       MAX(o.created_at) AS last_order_at
FROM posts p
LEFT JOIN orders o ON o.post_id = p.id
WHERE p.status = 'available'
GROUP BY p.id, p.title;

-- ---- Kiểm chứng ----
-- Hai phiên bản cùng 550 hàng và khác biệt 0 hàng (EXCEPT hai chiều đều rỗng).
WITH cu AS (
  SELECT p.id, p.title,
         (SELECT COUNT(*) FROM orders o WHERE o.post_id = p.id) AS order_count,
         (SELECT MAX(o.created_at) FROM orders o WHERE o.post_id = p.id) AS last_order_at
  FROM posts p WHERE p.status = 'available'
), moi AS (
  SELECT p.id, p.title, COUNT(o.id) AS order_count, MAX(o.created_at) AS last_order_at
  FROM posts p LEFT JOIN orders o ON o.post_id = p.id
  WHERE p.status = 'available' GROUP BY p.id, p.title
)
SELECT (SELECT count(*) FROM cu)  AS so_hang_cu,
       (SELECT count(*) FROM moi) AS so_hang_moi,
       (SELECT count(*) FROM (SELECT * FROM cu EXCEPT SELECT * FROM moi) x) AS cu_tru_moi,
       (SELECT count(*) FROM (SELECT * FROM moi EXCEPT SELECT * FROM cu) x) AS moi_tru_cu;

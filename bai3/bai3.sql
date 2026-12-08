-- Bài 3 – JOIN (dữ liệu: seed_truy_van.sql)

-- ============================================================
-- Cơ bản 1 – Màn hình danh sách tin và lịch sử đơn hàng
-- ============================================================

-- (a) Trang danh sách: 20 tin available mới nhất.
-- Mỗi JOIN nối bảng con với bảng cha qua khóa ngoại: posts.category_id -> categories.id,
-- posts.seller_id -> users.id. Đặt alias (p, c, u) cho ngắn và để phân biệt cột trùng tên (name, id).
-- id DESC làm tiêu chí phụ để thứ tự ổn định khi created_at trùng.
SELECT p.id, p.title, p.price,
       c.name   AS category,
       u.name   AS seller,
       u.rating AS seller_rating
FROM posts p
JOIN categories c ON c.id = p.category_id
JOIN users u      ON u.id = p.seller_id
WHERE p.status = 'available'
ORDER BY p.created_at DESC, p.id DESC
LIMIT 20;

-- (b) Bỏ LIMIT, đếm số hàng. Mong đợi: 550.
-- INNER JOIN chỉ giữ hàng có cặp khớp ở bảng kia. Ở đây không mất hàng nào vì
-- category_id và seller_id đều NOT NULL và có khóa ngoại: mỗi tin chắc chắn có đúng
-- một danh mục và một người bán => mỗi tin ghép được đúng 1 hàng, không thêm không bớt.
SELECT count(*) AS so_hang
FROM posts p
JOIN categories c ON c.id = p.category_id
JOIN users u      ON u.id = p.seller_id
WHERE p.status = 'available';

-- (c) Lịch sử đơn của một người mua: chọn buyer_id = 100 (có 10 đơn trong dữ liệu).
-- Đơn mới nhất trước: ORDER BY created_at DESC (id DESC làm tiêu chí phụ).
SELECT o.id AS order_id, o.status, o.amount, p.title, c.name AS category
FROM orders o
JOIN posts p      ON p.id = o.post_id
JOIN categories c ON c.id = p.category_id
WHERE o.buyer_id = 100
ORDER BY o.created_at DESC, o.id DESC;

-- (d) Đối chiếu 2 hàng đầu của (c) với dữ liệu gốc: tra từng bảng theo id.
-- Bước 1: lấy 2 đơn đầu tiên của (c) từ bảng orders (post_id cho biết tin nào).
SELECT id, post_id, status, amount
FROM orders
WHERE id IN (
  SELECT id FROM orders WHERE buyer_id = 100 ORDER BY created_at DESC, id DESC LIMIT 2
)
ORDER BY created_at DESC, id DESC;

-- Bước 2: với post_id vừa thấy, tra tiêu đề và category_id trong posts,
-- rồi tên danh mục trong categories. Kết quả phải trùng với 2 hàng đầu của (c).
SELECT p.id AS post_id, p.title, p.category_id, c.name AS category
FROM posts p, categories c
WHERE c.id = p.category_id
  AND p.id IN (
    SELECT post_id FROM orders WHERE buyer_id = 100 ORDER BY created_at DESC, id DESC LIMIT 2
  );

-- ============================================================
-- Cơ bản 2 – LEFT JOIN và vị trí điều kiện lọc
-- ============================================================

-- (a) Toàn bộ tin kèm tổng số đơn. Mong đợi: 1.000 hàng.
-- LEFT JOIN giữ MỌI hàng bên trái (posts), tin không có đơn thì cột của orders là NULL.
-- COUNT(o.id) bỏ qua NULL nên tin chưa có đơn ra 0 (COUNT(*) sẽ ra 1 — sai).
SELECT p.id, p.title, COUNT(o.id) AS so_don
FROM posts p
LEFT JOIN orders o ON o.post_id = p.id
GROUP BY p.id, p.title
ORDER BY p.id;

-- (b) Thêm cột số đơn completed, điều kiện trạng thái đặt trong ON. Mong đợi: 1.000 hàng.
-- Dùng hai lần LEFT JOIN: o = mọi đơn, oc = chỉ đơn completed (điều kiện nằm trong ON của oc).
-- Một tin có thể có 2 đơn (vd 1 completed + 1 cancelled), nối hai lần làm hàng nhân lên
-- nên đếm bằng COUNT(DISTINCT ...) để mỗi đơn chỉ tính một lần.
SELECT p.id, p.title,
       COUNT(DISTINCT o.id)  AS so_don,
       COUNT(DISTINCT oc.id) AS so_don_completed
FROM posts p
LEFT JOIN orders o  ON o.post_id  = p.id
LEFT JOIN orders oc ON oc.post_id = p.id AND oc.status = 'completed'
GROUP BY p.id, p.title
ORDER BY p.id;

-- (c) Đặt cùng điều kiện đó trong WHERE. Mong đợi: 350 hàng.
-- WHERE chạy SAU khi JOIN xong: tin chưa có đơn có o.status = NULL, "NULL = 'completed'"
-- không phải TRUE nên bị loại. LEFT JOIN vì thế bị biến thành INNER JOIN, mất 650 tin.
-- ON: quyết định hàng nào của bảng phải được GHÉP (hàng trái luôn còn).
-- WHERE: quyết định hàng nào của KẾT QUẢ được giữ lại.
SELECT p.id, p.title, COUNT(o.id) AS so_don_completed
FROM posts p
LEFT JOIN orders o ON o.post_id = p.id
WHERE o.status = 'completed'
GROUP BY p.id, p.title
ORDER BY p.id;

-- ---- Kiểm chứng ----
-- Cơ bản 1 (b): 550 = tổng tin available
SELECT (SELECT count(*) FROM posts p JOIN categories c ON c.id = p.category_id JOIN users u ON u.id = p.seller_id WHERE p.status = 'available') AS sau_join,
       (SELECT count(*) FROM posts WHERE status = 'available') AS tong_available;

-- Cơ bản 2: số hàng (a), (b), (c) = 1000, 1000, 350; số tin có 0 đơn ở (a)
SELECT (SELECT count(*) FROM (SELECT p.id FROM posts p LEFT JOIN orders o ON o.post_id = p.id GROUP BY p.id) t) AS hang_a,
       (SELECT count(*) FROM (SELECT p.id FROM posts p LEFT JOIN orders o ON o.post_id = p.id LEFT JOIN orders oc ON oc.post_id = p.id AND oc.status = 'completed' GROUP BY p.id) t) AS hang_b,
       (SELECT count(*) FROM posts p LEFT JOIN orders o ON o.post_id = p.id WHERE o.status = 'completed') AS hang_c,
       (SELECT count(*) FROM (SELECT p.id FROM posts p LEFT JOIN orders o ON o.post_id = p.id GROUP BY p.id HAVING COUNT(o.id) = 0) t) AS tin_0_don;

-- ============================================================
-- Nâng cao 1 – JOIN một bảng nhiều lần và anti-join
-- ============================================================

-- (a) 20 đánh giá mới nhất kèm tên người viết và người được đánh giá.
-- Cả hai cột reviewer_id, reviewee_id đều trỏ về users, nên JOIN users HAI lần
-- với hai alias khác nhau (rer, ree); thiếu alias thì PostgreSQL báo tên bị trùng.
SELECT r.id, r.stars, r.comment,
       rer.name AS reviewer,
       ree.name AS reviewee
FROM reviews r
JOIN users rer ON rer.id = r.reviewer_id
JOIN users ree ON ree.id = r.reviewee_id
ORDER BY r.created_at DESC, r.id DESC
LIMIT 20;

-- Kiểm chứng (a): không hàng nào người viết = người được đánh giá (QT1). Mong đợi: 0.
SELECT count(*) AS tu_danh_gia
FROM reviews r
JOIN users rer ON rer.id = r.reviewer_id
JOIN users ree ON ree.id = r.reviewee_id
WHERE rer.name = ree.name;

-- (b) Tin available chưa từng có đơn nào. Mong đợi: 457 hàng.
-- Cách 1: NOT EXISTS – "không tồn tại đơn nào của tin này".
SELECT p.id, p.title
FROM posts p
WHERE p.status = 'available'
  AND NOT EXISTS (SELECT 1 FROM orders o WHERE o.post_id = p.id)
ORDER BY p.id;

-- Cách 2: LEFT JOIN rồi giữ hàng không ghép được (cột bên orders là NULL) = anti-join.
SELECT p.id, p.title
FROM posts p
LEFT JOIN orders o ON o.post_id = p.id
WHERE p.status = 'available'
  AND o.id IS NULL
ORDER BY p.id;

-- Kiểm chứng (b): cùng 457 hàng và cùng tập id (EXCEPT hai chiều đều rỗng).
WITH c1 AS (
  SELECT p.id FROM posts p
  WHERE p.status = 'available' AND NOT EXISTS (SELECT 1 FROM orders o WHERE o.post_id = p.id)
), c2 AS (
  SELECT p.id FROM posts p LEFT JOIN orders o ON o.post_id = p.id
  WHERE p.status = 'available' AND o.id IS NULL
)
SELECT (SELECT count(*) FROM c1) AS hang_not_exists,
       (SELECT count(*) FROM c2) AS hang_left_join,
       (SELECT count(*) FROM (SELECT id FROM c1 EXCEPT SELECT id FROM c2) x) AS c1_tru_c2,
       (SELECT count(*) FROM (SELECT id FROM c2 EXCEPT SELECT id FROM c1) x) AS c2_tru_c1;

-- (c) Người dùng chưa từng đặt mua đơn nào. Mong đợi: 9 người.
-- Cách 1: NOT EXISTS
SELECT u.id, u.name
FROM users u
WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.buyer_id = u.id)
ORDER BY u.id;

-- Cách 2: LEFT JOIN ... IS NULL
SELECT u.id, u.name
FROM users u
LEFT JOIN orders o ON o.buyer_id = u.id
WHERE o.id IS NULL
ORDER BY u.id;

-- Cách 3: NOT IN với subquery
SELECT u.id, u.name
FROM users u
WHERE u.id NOT IN (SELECT buyer_id FROM orders)
ORDER BY u.id;

-- Vì sao NOT IN ra đúng ở đây nhưng nguy hiểm:
-- 1. "x NOT IN (a, b, NULL)" nghĩa là x<>a AND x<>b AND x<>NULL; "x<>NULL" cho NULL (không biết)
--    nên cả biểu thức không bao giờ là TRUE => WHERE loại hết, kết quả rỗng.
-- 2. Dữ liệu mẫu đúng vì orders.buyer_id là NOT NULL, subquery không bao giờ trả NULL.
-- 3. Nếu sau này cột cho phép NULL (hoặc subquery lấy từ cột nullable), chỉ một hàng NULL
--    là NOT IN trả 0 hàng, không báo lỗi. NOT EXISTS và LEFT JOIN ... IS NULL không mắc bẫy này.
-- Minh họa (không sửa dữ liệu): thêm một giá trị NULL vào tập con => 0 hàng thay vì 9.
SELECT count(*) AS not_in_co_null
FROM users
WHERE id NOT IN (SELECT buyer_id FROM orders UNION ALL SELECT NULL);

-- Kiểm chứng (c): 3 cách cùng 9 người.
SELECT (SELECT count(*) FROM users u WHERE NOT EXISTS (SELECT 1 FROM orders o WHERE o.buyer_id = u.id)) AS not_exists,
       (SELECT count(*) FROM users u LEFT JOIN orders o ON o.buyer_id = u.id WHERE o.id IS NULL)       AS left_join,
       (SELECT count(*) FROM users WHERE id NOT IN (SELECT buyer_id FROM orders))                       AS not_in;

-- ============================================================
-- Nâng cao 2 – Nhân bản hàng khi tổng hợp trên JOIN 1-n
-- ============================================================

-- (a) JOIN trực tiếp users -> posts -> orders rồi đếm: SAI.
-- Mỗi tin có k đơn thì tin đó xuất hiện k hàng sau JOIN, nên COUNT(p.id) đếm tin k lần.
-- (Tin chưa có đơn vẫn ra 1 hàng nhờ LEFT JOIN, tin có 2 đơn ra 2 hàng...)
SELECT u.id, COUNT(p.id) AS so_tin, COUNT(o.id) AS so_don
FROM users u
JOIN posts p        ON p.seller_id = u.id
LEFT JOIN orders o  ON o.post_id = p.id
GROUP BY u.id
ORDER BY u.id;

-- (b) Sửa cách 1: COUNT(DISTINCT p.id) – mỗi tin chỉ tính một lần dù bị nhân hàng.
-- Số đơn COUNT(o.id) vẫn đúng vì mỗi đơn chỉ nằm ở đúng một hàng.
SELECT u.id, COUNT(DISTINCT p.id) AS so_tin, COUNT(o.id) AS so_don
FROM users u
JOIN posts p        ON p.seller_id = u.id
LEFT JOIN orders o  ON o.post_id = p.id
GROUP BY u.id
ORDER BY u.id;

-- (b) Sửa cách 2: CTE tổng hợp từng quan hệ về mức một hàng/người bán TRƯỚC khi ghép,
-- nên không còn nhân hàng.
WITH tin AS (
  SELECT seller_id, COUNT(*) AS so_tin
  FROM posts
  GROUP BY seller_id
), don AS (
  SELECT p.seller_id, COUNT(*) AS so_don
  FROM orders o
  JOIN posts p ON p.id = o.post_id
  GROUP BY p.seller_id
)
SELECT u.id, tin.so_tin, COALESCE(don.so_don, 0) AS so_don
FROM users u
JOIN tin       ON tin.seller_id = u.id
LEFT JOIN don  ON don.seller_id = u.id
ORDER BY u.id;

-- ---- Kiểm chứng ----
-- Người bán id = 3: (a) cho 7 tin, (b) và COUNT(*) thật cho 5 tin.
SELECT (SELECT COUNT(p.id) FROM users u JOIN posts p ON p.seller_id = u.id LEFT JOIN orders o ON o.post_id = p.id WHERE u.id = 3)          AS a_so_tin,
       (SELECT COUNT(DISTINCT p.id) FROM users u JOIN posts p ON p.seller_id = u.id LEFT JOIN orders o ON o.post_id = p.id WHERE u.id = 3) AS b_so_tin,
       (SELECT COUNT(*) FROM posts WHERE seller_id = 3)                                                                                    AS that;

-- Toàn bộ: số người bán và số người bán bị (a) đếm lệch. Mong đợi: 198 người bán, 51 bị lệch;
-- bản (b) lệch 0 người so với COUNT(*) trên posts.
WITH a AS (
  SELECT u.id, COUNT(p.id) AS so_tin
  FROM users u JOIN posts p ON p.seller_id = u.id LEFT JOIN orders o ON o.post_id = p.id
  GROUP BY u.id
), b AS (
  SELECT u.id, COUNT(DISTINCT p.id) AS so_tin
  FROM users u JOIN posts p ON p.seller_id = u.id LEFT JOIN orders o ON o.post_id = p.id
  GROUP BY u.id
), thuc AS (
  SELECT seller_id AS id, COUNT(*) AS so_tin FROM posts GROUP BY seller_id
)
SELECT (SELECT count(*) FROM thuc) AS so_nguoi_ban,
       (SELECT count(*) FROM a JOIN thuc USING (id) WHERE a.so_tin <> thuc.so_tin) AS a_lech,
       (SELECT count(*) FROM b JOIN thuc USING (id) WHERE b.so_tin <> thuc.so_tin) AS b_lech;

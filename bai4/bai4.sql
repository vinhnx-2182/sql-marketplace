-- Bài 4 – Thao tác ghi và transaction (dữ liệu: seed_truy_van.sql)
--
-- Lưu ý: file này GHI dữ liệu thật (COMMIT ở Cơ bản 2 (a) và (d)).
-- Muốn trả dữ liệu về như ban đầu thì nạp lại seed_truy_van.sql.

-- ============================================================
-- Cơ bản 1 – Thao tác ghi với RETURNING
-- ============================================================

-- (a) INSERT một tin đăng mới, RETURNING lấy id và created_at do DB sinh.
-- Chỉ liệt kê các cột cần thiết; id (BIGSERIAL), status (DEFAULT 'available') và
-- created_at (DEFAULT now()) để DB tự điền. seller_id, category_id phải tồn tại vì có khóa ngoại.
-- RETURNING trả về luôn giá trị vừa sinh, không cần SELECT thêm một lượt.
INSERT INTO posts (title, description, price, seller_id, category_id)
VALUES ('Máy ảnh film Bài 4', 'Tin thử nghiệm cho bài tập ghi dữ liệu.', 2500000, 1, 2)
RETURNING id, created_at;

-- (b) UPDATE hạ giá 10%.
-- Trước khi ghi: SELECT với đúng điều kiện WHERE sẽ dùng cho UPDATE.
-- Mong đợi: đúng 1 hàng, price = 2500000.
SELECT id, title, price FROM posts WHERE title = 'Máy ảnh film Bài 4';

-- price là BIGINT nên dùng price * 9 / 10 (toàn số nguyên) thay vì price * 0.9 (ra numeric).
-- Giá trong seed là bội của 10.000 nên chia hết, không bị làm tròn.
-- Mong đợi: UPDATE 1, giá mới 2250000.
UPDATE posts
SET price = price * 9 / 10
WHERE title = 'Máy ảnh film Bài 4'
RETURNING id, title, price;

-- (c) DELETE chính tin đó.
-- Trước khi xóa: SELECT cùng điều kiện, mong đợi đúng 1 hàng.
SELECT id, title, price FROM posts WHERE title = 'Máy ảnh film Bài 4';

-- RETURNING * trả lại nguyên hàng vừa xóa để xác nhận xóa đúng hàng.
-- Mong đợi: DELETE 1.
DELETE FROM posts
WHERE title = 'Máy ảnh film Bài 4'
RETURNING *;

-- Kiểm tra đã mất. Mong đợi: 0.
SELECT count(*) AS con_lai FROM posts WHERE title = 'Máy ảnh film Bài 4';

-- Kiểm chứng: DELETE tin đã có đơn (id = 99, có đơn #99).
-- Mong đợi: lỗi, vì orders.post_id tham chiếu posts.id mà không có ON DELETE:
--   ERROR: update or delete on table "posts" violates foreign key constraint
--   "orders_post_id_fkey" on table "orders"
--   DETAIL: Key (id)=(99) is still referenced from table "orders".
-- DB từ chối để không có đơn nào trỏ vào tin không còn tồn tại (đơn "mồ côi").
DELETE FROM posts WHERE id = 99;

-- Tin 99 vẫn còn nguyên. Mong đợi: 1 hàng.
SELECT id, status FROM posts WHERE id = 99;

-- ============================================================
-- Cơ bản 2 – Transaction cho nghiệp vụ nhiều bước
-- ============================================================

-- (a) Hoàn tất đơn 61: đơn confirmed -> completed, tin reserved -> sold.
-- Hai lệnh UPDATE trên hai bảng phải cùng thành công hoặc cùng không: nếu chỉ một nửa
-- chạy thì đơn đã hoàn tất mà tin vẫn "đang giữ", hoặc ngược lại.

-- Trước: mong đợi đơn 61 confirmed, tin 61 reserved.
SELECT o.id AS order_id, o.status AS order_status, p.id AS post_id, p.status AS post_status
FROM orders o JOIN posts p ON p.id = o.post_id
WHERE o.id = 61;

BEGIN;

-- Điều kiện status trong WHERE là chốt an toàn: đơn không còn ở 'confirmed' thì 0 hàng bị đổi.
UPDATE orders
SET status = 'completed', updated_at = now()
WHERE id = 61 AND status = 'confirmed'
RETURNING id, status;

UPDATE posts
SET status = 'sold'
WHERE id = (SELECT post_id FROM orders WHERE id = 61) AND status = 'reserved'
RETURNING id, status;

COMMIT;

-- Sau COMMIT: mong đợi đơn 61 completed, tin 61 sold.
SELECT o.id AS order_id, o.status AS order_status, p.id AS post_id, p.status AS post_status
FROM orders o JOIN posts p ON p.id = o.post_id
WHERE o.id = 61;

-- (b) Phiên bản có một lệnh sai, ROLLBACK hủy toàn bộ (dùng đơn 62).
-- Lệnh thứ hai ghi 'da_ban' – không nằm trong CHECK (available, reserved, sold) nên báo lỗi.
-- Sau lỗi, transaction ở trạng thái "aborted": mọi lệnh tiếp theo bị bỏ qua
-- ("current transaction is aborted...") cho tới khi ROLLBACK.
BEGIN;

UPDATE orders
SET status = 'completed', updated_at = now()
WHERE id = 62 AND status = 'confirmed'
RETURNING id, status;

UPDATE posts
SET status = 'da_ban'
WHERE id = (SELECT post_id FROM orders WHERE id = 62)
RETURNING id, status;

ROLLBACK;

-- Kiểm chứng: mong đợi đơn 62 vẫn confirmed, tin 62 vẫn reserved
-- (lệnh UPDATE orders đã chạy được nhưng bị hủy theo).
SELECT o.id AS order_id, o.status AS order_status, p.id AS post_id, p.status AS post_status
FROM orders o JOIN posts p ON p.id = o.post_id
WHERE o.id = 62;

-- (c) Ba nghiệp vụ nào cần transaction?
--
-- 1) Đổi tiêu đề một tin: KHÔNG cần.
--    Chỉ một lệnh UPDATE trên một hàng. Một lệnh SQL đã là nguyên tử (atomic):
--    hoặc đổi xong, hoặc không đổi gì. Bọc BEGIN/COMMIT cũng không thêm được gì.
--
-- 2) Hủy đơn (đơn -> cancelled và tin -> available): CẦN.
--    Hai lệnh trên hai bảng cùng phản ánh một sự kiện. Nếu lệnh đầu chạy mà lệnh sau lỗi
--    (mất kết nối, vi phạm ràng buộc), đơn đã hủy nhưng tin vẫn reserved: không ai mua được tin đó.
--
-- 3) Ghi một đánh giá mới: phụ thuộc vào việc ghi những gì.
--    - Chỉ INSERT vào reviews: KHÔNG cần, vì một lệnh là nguyên tử (UNIQUE order_id đã chặn
--      đánh giá trùng đơn).
--    - Nhưng users.rating là giá trị dẫn xuất từ reviews (hồ sơ: "rating tính từ Review").
--      Nếu muốn cập nhật rating của người bán ngay khi có đánh giá thì phải INSERT reviews
--      và UPDATE users cùng lúc: hai bảng, CẦN transaction, nếu không đánh giá đã lưu mà
--      rating vẫn cũ (số liệu lệch nhau).
--
-- Nguyên tắc: cần transaction khi một nghiệp vụ gồm từ hai lệnh ghi trở lên mà chỉ
-- được phép "xong cả" hoặc "không gì cả".

-- (d) Transaction hủy đơn (dùng đơn 60: pending, tin 60 reserved).

-- Trước: mong đợi đơn 60 pending, tin 60 reserved.
SELECT o.id AS order_id, o.status AS order_status, p.id AS post_id, p.status AS post_status
FROM orders o JOIN posts p ON p.id = o.post_id
WHERE o.id = 60;

BEGIN;

-- Chỉ đơn đang hoạt động (pending, confirmed) mới hủy được.
UPDATE orders
SET status = 'cancelled', updated_at = now()
WHERE id = 60 AND status IN ('pending', 'confirmed')
RETURNING id, status;

-- Trả tin về available để người khác mua; chỉ đổi khi tin đang reserved.
UPDATE posts
SET status = 'available'
WHERE id = (SELECT post_id FROM orders WHERE id = 60) AND status = 'reserved'
RETURNING id, status;

COMMIT;

-- Sau: mong đợi đơn 60 cancelled, tin 60 available.
SELECT o.id AS order_id, o.status AS order_status, p.id AS post_id, p.status AS post_status
FROM orders o JOIN posts p ON p.id = o.post_id
WHERE o.id = 60;

-- ============================================================
-- Nâng cao 1 – Hai phiên song song: lost update và khóa hàng
-- ============================================================
-- Mở HAI cửa sổ terminal, mỗi cửa sổ một phiên psql:
--   docker exec -it sql-marketplace psql -U postgres -d marketplace
-- Mỗi bước ghi rõ phiên nào chạy; làm đúng thứ tự từ trên xuống.
-- Các lệnh này chạy tay ở hai phiên, không chạy cả file bằng một lệnh.

-- (a) Lost update trên tin 501 (giá 7.480.000, > 1 triệu).
--     Phiên 1 muốn giảm 100.000, phiên 2 muốn giảm 50.000. Mỗi phiên đọc giá rồi TỰ TÍNH giá mới.
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] SELECT id, price FROM posts WHERE id = 501;                -- 7480000
-- [P2] SELECT id, price FROM posts WHERE id = 501;                -- 7480000 (cùng giá cũ)
-- [P1] UPDATE posts SET price = 7380000 WHERE id = 501;           -- 7480000 - 100000
-- [P1] COMMIT;
-- [P2] UPDATE posts SET price = 7430000 WHERE id = 501;           -- 7480000 - 50000
-- [P2] COMMIT;
-- [P1] SELECT id, price FROM posts WHERE id = 501;                -- 7430000
--
-- Mong đợi: giá cuối 7.430.000, chỉ giảm 50.000. Lần giảm 100.000 của phiên 1 bị ghi đè mất.
-- Nguyên nhân: giá mới được tính ở ứng dụng từ giá ĐỌC TRƯỚC ĐÓ; lúc phiên 2 ghi, giá trong
-- DB đã đổi nhưng phiên 2 không biết, nên đè lên bằng con số đã lỗi thời.
--
-- Viết lại: để DB tính trên giá HIỆN TẠI trong chính câu UPDATE (đặt lại giá về 7480000 trước):
--   UPDATE posts SET price = 7480000 WHERE id = 501;
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] UPDATE posts SET price = price - 100000 WHERE id = 501 RETURNING id, price;   -- 7380000
-- [P2] UPDATE posts SET price = price - 50000  WHERE id = 501 RETURNING id, price;   -- đứng chờ
-- [P1] COMMIT;                                                                       -- P2 chạy tiếp
-- [P2] COMMIT;                                                                       -- P2 trả về 7330000
-- [P1] SELECT id, price FROM posts WHERE id = 501;                                   -- 7330000
--
-- Mong đợi: giá cuối 7.330.000 = 7.480.000 - 100.000 - 50.000, cả hai lần giảm đều còn.
-- Vì sao không mất cập nhật: UPDATE khóa hàng. Phiên 2 phải chờ phiên 1 COMMIT, rồi tính lại
-- "price - 50000" trên giá MỚI (7380000) chứ không dùng giá cũ. Việc đọc rồi tính giá nằm trong
-- một lệnh nguyên tử nên không có khoảng hở giữa "đọc" và "ghi".

-- (b) Đặt mua tin 500 (available, chưa có đơn) CÓ FOR UPDATE.
--     Nghiệp vụ: khóa hàng tin -> tạo đơn nếu tin còn available -> đổi tin sang reserved -> COMMIT.
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] SELECT id, status, price FROM posts WHERE id = 500 AND status = 'available' FOR UPDATE;
-- [P2] SELECT id, status, price FROM posts WHERE id = 500 AND status = 'available' FOR UPDATE;  -- đứng chờ
-- [P1] INSERT INTO orders (post_id, buyer_id, amount)
--      SELECT id, 10, price FROM posts WHERE id = 500 AND status = 'available';   -- INSERT 0 1
-- [P1] UPDATE posts SET status = 'reserved' WHERE id = 500;
-- [P1] COMMIT;                                       -- P2 chạy tiếp, SELECT ... FOR UPDATE ra 0 hàng
-- [P2] INSERT INTO orders (post_id, buyer_id, amount)
--      SELECT id, 20, price FROM posts WHERE id = 500 AND status = 'available';   -- INSERT 0 0
-- [P2] COMMIT;
-- [P1] SELECT id, post_id, buyer_id, status FROM orders WHERE post_id = 500;      -- đúng 1 đơn (buyer 10)
--
-- Mong đợi: chỉ phiên 1 tạo được đơn; phiên 2 nhận "INSERT 0 0" (không lỗi, không tạo gì).
-- FOR UPDATE khóa hàng tin 500, phiên 2 phải xếp hàng. Khi được chạy tiếp, nó đọc lại hàng và
-- thấy status đã là 'reserved' nên điều kiện status = 'available' không còn đúng => 0 hàng.

-- (c) Đặt lại trạng thái ban đầu rồi chạy lại KHÔNG dùng FOR UPDATE.
-- Đặt lại (chạy ở một phiên bất kỳ):
--   DELETE FROM orders WHERE post_id = 500;
--   UPDATE posts SET status = 'available' WHERE id = 500;
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] SELECT id, status FROM posts WHERE id = 500;      -- available
-- [P2] SELECT id, status FROM posts WHERE id = 500;      -- available (cả hai cùng thấy còn trống)
-- [P1] INSERT INTO orders (post_id, buyer_id, amount) VALUES (500, 10, 18300000);   -- INSERT 0 1
-- [P2] INSERT INTO orders (post_id, buyer_id, amount) VALUES (500, 20, 18300000);   -- đứng chờ
-- [P1] UPDATE posts SET status = 'reserved' WHERE id = 500;
-- [P1] COMMIT;                                           -- P2 nhận lỗi
-- [P2] COMMIT;                                           -- in ra ROLLBACK
--
-- Mong đợi: phiên 2 nhận
--   ERROR: duplicate key value violates unique constraint "one_active_order_per_post"
--   DETAIL: Key (post_id)=(500) already exists.
-- Lệnh COMMIT của phiên 2 in ra ROLLBACK: transaction đã ở trạng thái lỗi, COMMIT không còn
-- tác dụng, toàn bộ phiên 2 bị hủy. Vẫn chỉ có 1 đơn, nhưng nhờ chỉ mục duy nhất một phần
-- (quy tắc 3) chặn lại, không phải nhờ logic ứng dụng.
--
-- Khác biệt về phía ứng dụng:
--   - Có FOR UPDATE: phiên thua không gặp lỗi. Nó chờ, đọc lại, thấy tin đã bị giữ và nhận 0 hàng
--     nên ứng dụng xử lý như một nhánh bình thường ("tin đã có người đặt"), transaction vẫn dùng được.
--   - Không FOR UPDATE: phiên thua gặp ngoại lệ vi phạm ràng buộc (mã 23505). Ứng dụng phải bắt
--     lỗi, ROLLBACK, rồi mới báo người dùng; transaction đã hỏng nên không làm tiếp được gì trong nó.
--   Chỉ mục duy nhất vẫn là chốt chặn cuối cùng cho dữ liệu đúng ở cả hai cách; FOR UPDATE chỉ làm
--   cho đường thua êm hơn và dễ đoán hơn.

-- ============================================================
-- Nâng cao 2 – Tái hiện và phòng tránh deadlock
-- ============================================================
-- Dùng tin A = 502 và tin B = 603. Phiên 1 cộng 1000 vào giá, phiên 2 cộng 2000.

-- (a) Hai phiên khóa hai tin theo thứ tự ngược nhau.
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] UPDATE posts SET price = price + 1000 WHERE id = 502;   -- P1 giữ khóa tin 502
-- [P2] UPDATE posts SET price = price + 2000 WHERE id = 603;   -- P2 giữ khóa tin 603
-- [P1] UPDATE posts SET price = price + 1000 WHERE id = 603;   -- P1 chờ P2
-- [P2] UPDATE posts SET price = price + 2000 WHERE id = 502;   -- P2 chờ P1 -> vòng chờ
-- (khoảng 1 giây sau PostgreSQL phát hiện vòng chờ)
-- [P1] COMMIT;
-- [P2] COMMIT;
-- [P1] SELECT id, price FROM posts WHERE id IN (502, 603) ORDER BY id;
--
-- Mong đợi: một phiên nhận ERROR: deadlock detected (DETAIL nêu hai process chờ nhau) và
-- bị hủy; phiên còn lại hết chờ và chạy tiếp. COMMIT của phiên bị hủy in ra ROLLBACK.
-- Lần chạy thử: phiên 2 bị hủy, phiên 1 chạy tiếp; giá cuối 502 = 2171000, 603 = 9171000
-- (gốc 2170000 và 9170000, chỉ có phần +1000 của phiên 1).

-- (b) Cả hai phiên cùng cập nhật theo thứ tự id tăng dần (502 rồi 603).
--
-- [P1] BEGIN;
-- [P2] BEGIN;
-- [P1] UPDATE posts SET price = price + 1000 WHERE id = 502;
-- [P2] UPDATE posts SET price = price + 2000 WHERE id = 502;   -- chờ P1
-- [P1] UPDATE posts SET price = price + 1000 WHERE id = 603;
-- [P1] COMMIT;                                                 -- P2 hết chờ, chạy tiếp
-- [P2] UPDATE posts SET price = price + 2000 WHERE id = 603;
-- [P2] COMMIT;
-- [P1] SELECT id, price FROM posts WHERE id IN (502, 603) ORDER BY id;
--
-- Mong đợi: không có lỗi nào, cả hai COMMIT thành công; giá cuối 502 = 2173000, 603 = 9173000
-- (cộng đủ 1000 + 2000 ở cả hai tin).
-- Vì sao hết deadlock: deadlock cần một vòng chờ (P1 chờ P2 và P2 chờ P1). Khi mọi phiên khóa
-- theo cùng một thứ tự, phiên nào chưa có khóa tin đầu thì chưa thể đang giữ khóa tin sau, nên
-- phiên đến sau chỉ chờ ở tin đầu, tức chỉ có thể chờ phiên đến trước, không thể ngược lại.
-- Quan hệ "chờ" chỉ đi theo một chiều nên không khép thành vòng; phiên trước xong thì phiên
-- sau chạy tiếp. Quy ước thứ tự khóa (ví dụ luôn id tăng dần) là cách phòng deadlock chuẩn.

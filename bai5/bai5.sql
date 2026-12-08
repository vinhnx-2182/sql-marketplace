-- Bài 5 – Hiệu năng truy vấn (dữ liệu: seed_hieu_nang.sql)
--
-- File chạy lại được: dòng DROP INDEX dưới đây đưa posts về trạng thái ban đầu
-- (chỉ có khóa chính), để (a) luôn đo được "trước khi có chỉ mục".
-- Số đo (ms) thay đổi theo máy và theo lần chạy; so sánh theo tỷ lệ, không theo số tuyệt đối.
-- Mẹo: chạy mỗi EXPLAIN ANALYZE hai lần, lấy lần thứ hai (dữ liệu đã nằm trong bộ nhớ đệm).

DROP INDEX IF EXISTS idx_posts_seller_created, idx_posts_category_id, idx_posts_seller_id;

-- ============================================================
-- Cơ bản 1 – Đọc EXPLAIN, thêm chỉ mục và đo lại
-- ============================================================

-- (a) Ba truy vấn lọc posts, chưa có chỉ mục nào ngoài khóa chính.
-- Cách đọc mỗi dòng của kế hoạch: tên nút (loại scan), cost=khởi động..tổng (đơn vị tương đối của
-- bộ tối ưu, không phải ms), rows=số hàng ƯỚC TÍNH; ANALYZE thêm actual time (ms) và rows THỰC TẾ.

-- Truy vấn 1: theo seller_id = 555.
-- Kết quả: Seq Scan (song song, có Gather), cost ~5312, rows ước tính 99, thực tế 114, ~10 ms
-- (lần đầu lạnh có thể 40+ ms).
-- Không có chỉ mục trên seller_id nên phải đọc cả 200.000 hàng để lọc ra 114 hàng.
EXPLAIN ANALYZE SELECT * FROM posts WHERE seller_id = 555;

-- Truy vấn 2: theo category_id = 3.
-- Kết quả: Seq Scan, cost ~5761, rows ước tính ~24.000, thực tế 24.872, ~15 ms.
-- Cũng đọc toàn bảng; điểm khác là hàng khớp rất nhiều (~12% bảng).
EXPLAIN ANALYZE SELECT * FROM posts WHERE category_id = 3;

-- Truy vấn 3: theo id = 12345.
-- Kết quả: Index Scan using posts_pkey, cost ~8.44, rows 1, ~0.05 ms.
-- Dùng chỉ mục ngay từ đầu vì id là khóa chính: PostgreSQL tự tạo chỉ mục B-tree duy nhất cho
-- PRIMARY KEY (posts_pkey). seller_id và category_id là khóa ngoại nhưng PostgreSQL KHÔNG tự
-- tạo chỉ mục cho khóa ngoại, nên hai truy vấn kia phải quét tuần tự.
EXPLAIN ANALYZE SELECT * FROM posts WHERE id = 12345;

-- (b) Tạo chỉ mục cho seller_id rồi chạy lại truy vấn 1.
CREATE INDEX idx_posts_seller_id ON posts (seller_id);

-- Kết quả: Bitmap Heap Scan + Bitmap Index Scan on idx_posts_seller_id, cost ~347,
-- ~0.1–0.5 ms. So với ~10 ms trước đó: nhanh hơn hàng chục lần (đề nói ~70 lần; con số cụ thể
-- phụ thuộc máy và bộ nhớ đệm, có lần đo được hơn 100 lần).
-- Chỉ mục tra thẳng seller_id = 555, ra danh sách vị trí của 114 hàng, rồi chỉ đọc đúng
-- các trang chứa chúng (Heap Blocks: exact=112 trang) thay vì cả bảng.
EXPLAIN ANALYZE SELECT * FROM posts WHERE seller_id = 555;
EXPLAIN ANALYZE SELECT * FROM posts WHERE seller_id = 555;

-- (c) Tạo chỉ mục cho category_id rồi chạy lại truy vấn 2.
CREATE INDEX idx_posts_category_id ON posts (category_id);

-- Kết quả: vẫn dùng chỉ mục (Bitmap Heap Scan on posts), nhưng chỉ nhanh hơn khoảng 2 lần
-- (~15 ms xuống ~7 ms), cost ~3833 so với ~5761.
EXPLAIN ANALYZE SELECT * FROM posts WHERE category_id = 3;
EXPLAIN ANALYZE SELECT * FROM posts WHERE category_id = 3;

-- (d) Vì sao hai chỉ mục cải thiện chênh nhau nhiều?
-- Do độ chọn lọc (selectivity): chỉ mục chỉ có lợi khi điều kiện lọc loại bỏ gần hết dữ liệu.
-- seller_id = 555 chỉ khớp 114 / 200.000 hàng (~0.06%): chỉ mục bỏ qua ~99.9% bảng nên nhanh gấp hàng trăm lần.
-- category_id = 3 khớp 24.872 hàng (~12%): hàng của một danh mục nằm rải khắp bảng nên chỉ mục vẫn
-- phải đọc 3.258 trong 3.261 trang (Heap Blocks: exact=3258), tức gần như cả bảng; chỉ tiết kiệm
-- được công lọc từng hàng. Chỉ mục trên cột có ít giá trị phân biệt (8 danh mục) lợi ích rất thấp.

-- ============================================================
-- Cơ bản 2 – Chỉ mục cho trang "tin đăng của tôi"
-- ============================================================

-- (a) Lọc theo seller_id, sắp xếp created_at DESC, lấy 20 tin; chỉ mục hiện có: idx_posts_seller_id.
-- Kế hoạch: Limit -> Sort (Sort Key: created_at DESC, top-N heapsort) -> Bitmap Heap Scan
-- -> Bitmap Index Scan on idx_posts_seller_id. Nút Sort có mặt: chỉ mục seller_id chỉ giúp LỌC,
-- không giữ thứ tự created_at, nên PostgreSQL lấy cả 114 hàng của người bán rồi sắp xếp, chỉ để
-- giữ 20 hàng đầu. Thời gian ~0.2 ms; với người bán có hàng chục nghìn tin thì Sort sẽ đắt.
EXPLAIN ANALYZE
SELECT * FROM posts WHERE seller_id = 555 ORDER BY created_at DESC LIMIT 20;

-- (b) Chỉ mục phục vụ cả lọc lẫn thứ tự sắp xếp: chỉ mục ghép (seller_id, created_at DESC).
-- Cột đầu là điều kiện bằng (seller_id = ...) để nhảy tới đúng nhóm; cột thứ hai theo đúng thứ tự
-- ORDER BY nên trong nhóm đó các hàng đã xếp sẵn mới nhất trước. Thứ tự cột quan trọng: đặt
-- (created_at, seller_id) thì không dùng được cho truy vấn này.
CREATE INDEX idx_posts_seller_created ON posts (seller_id, created_at DESC);

-- Kết quả: Limit -> Index Scan using idx_posts_seller_created, không còn nút Sort.
-- PostgreSQL đọc đúng 20 hàng đầu rồi dừng (rows=20 ngay ở Index Scan), thay vì 114 hàng.
EXPLAIN ANALYZE
SELECT * FROM posts WHERE seller_id = 555 ORDER BY created_at DESC LIMIT 20;

-- (c) Đánh đổi khi thêm chỉ mục này:
-- Mỗi lần đăng tin mới (INSERT) PostgreSQL phải cập nhật thêm chỉ mục này (và cả các chỉ mục khác
-- của bảng), nên ghi chậm hơn một chút và chiếm thêm ổ đĩa. Đổi lại trang "tin đăng của tôi" nhanh
-- và ổn định dù người bán có bao nhiêu tin. Đọc nhiều hơn ghi thì đáng; ngoài ra idx_posts_seller_id
-- đã thừa vì chỉ mục ghép phủ luôn điều kiện seller_id (có thể xóa để bớt chi phí ghi).

-- ============================================================
-- Nâng cao 1 – Composite index và covering index
-- ============================================================
-- Muốn thấy đủ hiện tượng ở (b), bảng posts phải CHƯA được VACUUM. Seed chỉ chạy ANALYZE,
-- nhưng autovacuum có thể kịp chạy sau vài phút (xem: SELECT last_autovacuum FROM pg_stat_user_tables
-- WHERE relname = 'posts'). Nếu đã chạy: nạp lại seed_hieu_nang.sql, rồi chạy dòng dưới để tạm tắt nó.
ALTER TABLE posts SET (autovacuum_enabled = false);
DROP INDEX IF EXISTS idx_posts_seller_status, idx_posts_seller_cover, idx_posts_created_id;

-- (a) Chỉ mục ghép (seller_id, status).
CREATE INDEX idx_posts_seller_status ON posts (seller_id, status);

-- Truy vấn 1 – lọc cả hai cột. Mong đợi: Bitmap Index Scan on idx_posts_seller_status với
-- Index Cond gồm cả seller_id và status; ~0.15 ms.
EXPLAIN ANALYZE SELECT * FROM posts WHERE seller_id = 555 AND status = 'available';

-- Truy vấn 2 – chỉ lọc seller_id (cột ĐẦU của chỉ mục). Mong đợi: vẫn dùng idx_posts_seller_status,
-- Index Cond chỉ có seller_id; ~0.08 ms.
EXPLAIN ANALYZE SELECT * FROM posts WHERE seller_id = 555;

-- Truy vấn 3 – chỉ lọc status (cột THỨ HAI). Mong đợi: Seq Scan, ~15 ms, không dùng chỉ mục.
EXPLAIN ANALYZE SELECT * FROM posts WHERE status = 'available';

-- Vì sao: chỉ mục B-tree ghép sắp xếp theo seller_id trước, trong cùng seller_id mới xếp theo status
-- (như danh bạ xếp theo họ rồi tới tên). Tìm theo họ thì nhảy thẳng tới đúng nhóm; chỉ biết tên thì
-- không tìm được vì cùng một tên nằm rải rác ở mọi nhóm họ. Đây là quy tắc "cột trái nhất" (leftmost
-- prefix): chỉ mục (a, b) phục vụ được điều kiện trên a hoặc trên (a, b), không phục vụ riêng b.
-- Thêm nữa status chỉ có 3 giá trị ('available' chiếm 70%), nên dù có chỉ mục riêng cho status,
-- bộ tối ưu vẫn chọn quét tuần tự vì chỉ mục chẳng loại bỏ được bao nhiêu hàng.

-- (b) Covering index. Truy vấn chỉ cần seller_id và price.
-- INCLUDE (price) lưu thêm price vào chỉ mục (không dùng để tìm kiếm, chỉ để đọc), nên chỉ mục
-- chứa đủ mọi cột truy vấn cần và PostgreSQL không phải đọc bảng.
CREATE INDEX idx_posts_seller_cover ON posts (seller_id) INCLUDE (price);

-- Chưa VACUUM. Mong đợi: Bitmap Heap Scan on posts (width=16 vì chỉ lấy 2 cột), Bitmap Index Scan
-- on idx_posts_seller_cover, KHÔNG phải Index Only Scan, dù chỉ mục đã đủ cột.
-- Lý do: Index Only Scan chỉ bỏ qua việc đọc bảng cho những trang mà visibility map ghi là
-- "mọi hàng đều thấy được bởi mọi transaction" (all-visible). Seed vừa nạp xong chưa có trang nào
-- được đánh dấu như vậy, bộ tối ưu biết điều đó (pg_class.relallvisible = 0) nên không chọn
-- Index Only Scan. (Chỉ mục không biết hàng nào còn hiệu lực với transaction hiện tại, thông tin
-- đó chỉ có trong bảng, trừ khi visibility map cho phép bỏ qua.)
EXPLAIN ANALYZE SELECT seller_id, price FROM posts WHERE seller_id = 555;

-- VACUUM dọn hàng chết và cập nhật visibility map.
VACUUM posts;

-- Mong đợi: Index Only Scan using idx_posts_seller_cover, Heap Fetches: 0 (không phải quay lại
-- bảng lần nào); ~0.03 ms.
EXPLAIN ANALYZE SELECT seller_id, price FROM posts WHERE seller_id = 555;

ALTER TABLE posts RESET (autovacuum_enabled);

-- ============================================================
-- Nâng cao 2 – Hai vấn đề sinh từ tầng ứng dụng
-- ============================================================

-- (a) N+1.
-- Mã ứng dụng điển hình (giả mã) cho trang danh sách tin:
--     posts = db.query("SELECT id, title, price, seller_id FROM posts ORDER BY created_at DESC, id DESC LIMIT 20")   -- 1 truy vấn
--     for post in posts:                                                                                            -- 20 vòng
--         post.seller = db.query("SELECT name FROM users WHERE id = $1", post.seller_id)                           -- 20 truy vấn
-- Tổng: 1 + 20 = 21 truy vấn (1 lấy danh sách + N lấy từng người bán, N = 20, nên gọi là "N+1").
-- Mỗi truy vấn là một lần đi về tới database (độ trễ mạng, parse, plan), nên 21 lần chậm hơn
-- nhiều so với một lần dù từng truy vấn riêng lẻ rất nhanh; tăng LIMIT lên 100 thì thành 101 truy vấn.
--
-- Tái hiện bằng psql: \gexec chạy từng hàng kết quả như một câu lệnh, tức vòng lặp ở phía ứng dụng.
-- Đếm số lệnh qua nhật ký (xem docker logs sql-marketplace); mong đợi 21:
--   SET log_statement = 'all';
--   \o /dev/null
--   /* nplus1 */ SELECT format('/* nplus1 */ SELECT name FROM users WHERE id = %s', seller_id)
--   FROM (SELECT seller_id FROM posts ORDER BY created_at DESC, id DESC LIMIT 20) t \gexec
--   \o
--
-- Thay bằng MỘT truy vấn: JOIN gộp tên người bán vào ngay trong danh sách. Mong đợi: 20 hàng,
-- mỗi hàng kèm seller_name, đếm trong nhật ký được 1 lệnh.
SELECT p.id, p.title, p.price, u.name AS seller_name
FROM posts p
JOIN users u ON u.id = p.seller_id
ORDER BY p.created_at DESC, p.id DESC
LIMIT 20;

-- Liên hệ ORM ở NestJS: N+1 thường xuất hiện khi lấy danh sách rồi truy cập quan hệ trong vòng lặp.
-- Với TypeORM: lấy posts bằng find(), rồi gọi userRepo.findOne(post.sellerId) trong vòng lặp (hoặc dùng
-- quan hệ lazy: mỗi lần đọc `await post.seller` bắn thêm một truy vấn). Với Prisma: gọi
-- prisma.user.findUnique cho từng tin. ORM che mất SQL nên dễ không nhận ra có 21 truy vấn bên dưới.
-- Cách sửa: yêu cầu ORM nạp quan hệ cùng lúc, như find({ relations: { seller: true } }) hoặc
-- createQueryBuilder().leftJoinAndSelect('post.seller', 'seller') của TypeORM (sinh JOIN như trên),
-- include: { seller: true } của Prisma (gộp thành 2 truy vấn). Muốn chắc: bật log truy vấn của ORM
-- (logging: true) và đếm số lệnh gửi đi cho một request.

-- (b) Keyset pagination.
CREATE INDEX idx_posts_created_id ON posts (created_at DESC, id DESC);

-- Phân trang OFFSET: trang thứ 5.001 (OFFSET 100000 LIMIT 20).
-- Mong đợi: Index Scan using idx_posts_created_id với rows=100020 ở nút Index Scan; ~30–40 ms
-- (đề nêu ~68 ms; tùy máy). PostgreSQL phải đi qua 100.000 hàng đầu rồi vứt đi mới tới 20 hàng cần lấy,
-- nên OFFSET càng lớn càng chậm.
EXPLAIN ANALYZE
SELECT id, title, price, created_at FROM posts
ORDER BY created_at DESC, id DESC
LIMIT 20 OFFSET 100000;

-- Mốc của hàng cuối trang đó = hàng thứ 100.020 (OFFSET 100019 LIMIT 1). \gset lưu hai giá trị vào
-- biến psql c_at và c_id để dùng ở dưới (mỗi lần nạp seed lại, created_at khác vì dựa trên now()).
SELECT created_at AS c_at, id AS c_id FROM posts ORDER BY created_at DESC, id DESC OFFSET 100019 LIMIT 1 \gset
SELECT :'c_at' AS c_at, :c_id AS c_id;

-- Bản keyset: "lấy 20 hàng nằm sau mốc". Lần chạy thử có mốc ('2025-12-24 10:10:09.822351+00', 5646).
-- So sánh hàng (created_at, id) khớp đúng thứ tự chỉ mục (created_at DESC, id DESC), nên chỉ mục nhảy
-- thẳng tới mốc rồi đọc 20 hàng: Index Cond có ROW(created_at, id) < ROW(...), rows=20, ~0.02–0.1 ms.
-- id là tiêu chí phụ bắt buộc: created_at trùng nhau nhiều (hàng trăm tin cùng thời điểm), thiếu id
-- thì mốc không xác định được duy nhất và có thể bỏ sót hoặc lặp hàng.
EXPLAIN ANALYZE
SELECT id, title, price, created_at FROM posts
WHERE (created_at, id) < (:'c_at', :c_id)
ORDER BY created_at DESC, id DESC
LIMIT 20;

-- Kiểm tra bản keyset trả đúng 20 hàng của trang kế tiếp (OFFSET 100020). Mong đợi: lech = 0.
SELECT count(*) AS lech FROM (
  (SELECT id FROM posts WHERE (created_at, id) < (:'c_at', :c_id)
   ORDER BY created_at DESC, id DESC LIMIT 20)
  EXCEPT
  (SELECT id FROM posts ORDER BY created_at DESC, id DESC LIMIT 20 OFFSET 100020)
) t;

-- Đánh đổi của keyset:
--   - Không nhảy thẳng tới trang số k được: chỉ đi "trang kế" hoặc "trang trước" từ một mốc đã biết
--     (hợp với cuộn vô hạn / nút "xem thêm", không hợp với ô nhập số trang).
--   - Client phải giữ và gửi lại mốc (created_at, id) của hàng cuối trang.
--   - Cần khóa sắp xếp ổn định và duy nhất (created_at + id) và một chỉ mục đúng thứ tự đó.
--   - Bù lại: tốc độ ổn định ở mọi độ sâu, và không bị lặp/sót hàng khi có tin mới chen vào giữa
--     các lần tải trang (OFFSET bị lệch vì mọi hàng dịch chỗ).

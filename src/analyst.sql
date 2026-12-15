-- PHÂN TÍCH KINH DOANH (PostgreSQL)
-- Chạy sau explore.sql (khóa chính/khóa ngoại) và clean.sql (cột unit_cost, unit_price).
-- Doanh thu = quantity * unit_price (giá niêm yết USD), không quy đổi theo tỷ giá.

-- 0. VIEW DÙNG CHUNG: mỗi dòng là một line item kèm doanh thu và lợi nhuận gộp
CREATE OR REPLACE VIEW v_sales_detail AS
SELECT
	s.order_number,
	s.line_item,
	s.order_date::DATE AS order_date,
	s.delivery_date::DATE AS delivery_date,
	EXTRACT(YEAR FROM s.order_date)::INT AS order_year,
	s.customerkey,
	s.storekey,
	CASE WHEN s.storekey = 0 THEN 'Online' ELSE 'Offline' END AS channel,
	p.productkey,
	p.product_name,
	p.brand,
	p.category,
	p.subcategory,
	s.quantity,
	s.quantity * p.unit_price AS revenue,
	s.quantity * (p.unit_price - p.unit_cost) AS gross_profit
FROM sales AS s
JOIN products AS p USING (productkey);

-- 1. TỔNG QUAN
-- 1.1 KPI toàn kỳ
SELECT
	COUNT(DISTINCT order_number) AS total_orders,
	ROUND(SUM(revenue), 2) AS total_revenue,
	ROUND(SUM(gross_profit), 2) AS gross_profit,
	ROUND(100 * SUM(gross_profit) / SUM(revenue), 2) AS margin_pct,
	ROUND(SUM(revenue) / COUNT(DISTINCT order_number), 2) AS aov,
	ROUND(AVG(delivery_date - order_date), 2) AS avg_delivery_days_online
FROM v_sales_detail;
-- Nhận xét: 26326 đơn, doanh thu 55.76M, biên lợi nhuận gộp 58.58%, AOV 2117.89.

-- 1.2 Doanh thu theo năm và tăng trưởng
WITH yearly AS (
	SELECT
		order_year,
		COUNT(DISTINCT order_number) AS orders,
		SUM(revenue) AS revenue,
		SUM(revenue) FILTER (WHERE channel = 'Online') AS online_revenue
	FROM v_sales_detail
	GROUP BY order_year
)
SELECT
	order_year,
	orders,
	ROUND(revenue, 2) AS revenue,
	ROUND(100 * (revenue / LAG(revenue) OVER (ORDER BY order_year) - 1), 1) AS yoy_pct,
	ROUND(100 * online_revenue / revenue, 1) AS online_share_pct
FROM yearly
ORDER BY order_year;
-- Nhận xét: tăng trưởng đến 2019 (18.26M), giảm 49.1% trong 2020. Năm 2021 chỉ có dữ liệu đến 20/02.
-- Tỷ trọng online tăng đều qua từng năm.

-- 1.3 So sánh từng tháng của 2020 với cùng kỳ 2019
SELECT
	EXTRACT(MONTH FROM order_date)::INT AS order_month,
	ROUND(SUM(revenue) FILTER (WHERE order_year = 2019), 2) AS revenue_2019,
	ROUND(SUM(revenue) FILTER (WHERE order_year = 2020), 2) AS revenue_2020,
	ROUND(100 * (SUM(revenue) FILTER (WHERE order_year = 2020)
		/ SUM(revenue) FILTER (WHERE order_year = 2019) - 1), 1) AS yoy_pct
FROM v_sales_detail
WHERE order_year IN (2019, 2020)
GROUP BY order_month
ORDER BY order_month;
-- Nhận xét: tháng 1-2/2020 vẫn tăng, từ tháng 5/2020 giảm kéo dài (-45% đến -85%).

-- 1.4 Khoảng trống dữ liệu: các giai đoạn trên 5 ngày không có đơn hàng nào
WITH order_days AS (
	SELECT DISTINCT order_date
	FROM v_sales_detail
),
gaps AS (
	SELECT
		LAG(order_date) OVER (ORDER BY order_date) AS last_order_before,
		order_date AS first_order_after
	FROM order_days
)
SELECT
	last_order_before,
	first_order_after,
	first_order_after - last_order_before - 1 AS days_without_orders
FROM gaps
WHERE first_order_after - last_order_before > 5
ORDER BY last_order_before;
-- Nhận xét: năm nào cũng trống khoảng 18/03 - 23/04, ở mọi quốc gia và cả hai kênh.
-- Nhiều khả năng là thiếu dữ liệu, không nên kết luận về mùa vụ ở tháng 3-4.

-- 2. SẢN PHẨM
-- 2.1 Doanh thu, tỷ trọng và biên lợi nhuận theo danh mục
SELECT
	category,
	SUM(quantity) AS quantity,
	ROUND(SUM(revenue), 2) AS revenue,
	ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS revenue_share_pct,
	ROUND(100 * SUM(gross_profit) / SUM(revenue), 1) AS margin_pct
FROM v_sales_detail
GROUP BY category
ORDER BY revenue DESC;
-- Nhận xét: Computers chiếm 34.6% doanh thu. Biên cao nhất là Music, Movies and Audio Books (61.0%),
-- thấp nhất là Games and Toys (54.7%).

-- 2.2 Biên lợi nhuận trong nhóm Computers
SELECT
	subcategory,
	ROUND(SUM(revenue), 2) AS revenue,
	ROUND(100 * SUM(gross_profit) / SUM(revenue), 1) AS margin_pct
FROM v_sales_detail
WHERE category = 'Computers'
GROUP BY subcategory
ORDER BY revenue DESC;
-- Nhận xét: Desktops chiếm 51% doanh thu Computers nhưng biên chỉ 56.8%, trong khi Monitors và
-- Projectors & Screens đạt 62.6%.

-- 2.3 Top 10 sản phẩm bán chạy nhất theo số lượng
SELECT
	product_name,
	brand,
	SUM(quantity) AS quantity,
	ROUND(SUM(revenue), 2) AS revenue,
	ROUND(100 * SUM(gross_profit) / SUM(revenue), 1) AS margin_pct
FROM v_sales_detail
GROUP BY productkey, product_name, brand
ORDER BY quantity DESC, revenue DESC
LIMIT 10;

-- 3. CỬA HÀNG
-- 3.1 Hiệu quả cửa hàng offline theo quốc gia: theo cửa hàng và theo m2
WITH store_revenue AS (
	SELECT
		st.storekey,
		st.country,
		st.square_meters::NUMERIC AS square_meters,
		SUM(v.revenue) AS revenue
	FROM v_sales_detail AS v
	JOIN stores AS st USING (storekey)
	WHERE v.channel = 'Offline'
	GROUP BY st.storekey, st.country, st.square_meters
)
SELECT
	COALESCE(country, 'TOTAL') AS country,
	COUNT(*) AS stores_with_sales,
	ROUND(SUM(revenue), 2) AS revenue,
	ROUND(SUM(revenue) / COUNT(*), 2) AS revenue_per_store,
	ROUND(SUM(revenue) / SUM(square_meters), 2) AS revenue_per_m2
FROM store_revenue
GROUP BY ROLLUP (country)
ORDER BY GROUPING(country), revenue_per_m2 DESC;
-- Nhận xét: toàn chuỗi đạt 555.85 USD/m2. Pháp thấp nhất theo cửa hàng (cửa hàng nhỏ) nhưng đứng thứ 3 theo m2.
-- Úc và Hà Lan thấp nhất theo m2.

-- 3.2 Cửa hàng không có giao dịch nào, hoặc ngừng phát sinh giao dịch trước năm 2020
SELECT
	st.storekey,
	st.country,
	st.state,
	MAX(s.order_date)::DATE AS last_order_date,
	CASE WHEN MAX(s.order_date) IS NULL THEN 'No transaction' ELSE 'Stopped mid-period' END AS status
FROM stores AS st
LEFT JOIN sales AS s USING (storekey)
GROUP BY st.storekey, st.country, st.state
HAVING MAX(s.order_date) IS NULL OR MAX(s.order_date) < DATE '2020-01-01'
ORDER BY status, st.storekey;
-- Nhận xét: 9 cửa hàng không có giao dịch, 5 cửa hàng ngừng giữa kỳ.

-- 4. KHÁCH HÀNG
-- 4.1 KPI khách hàng toàn kỳ
WITH customer_summary AS (
	SELECT
		customerkey,
		COUNT(DISTINCT order_number) AS orders,
		SUM(revenue) AS revenue
	FROM v_sales_detail
	GROUP BY customerkey
)
SELECT
	COUNT(*) AS active_customers,
	ROUND(AVG(revenue), 2) AS revenue_per_customer,
	ROUND(AVG(orders), 2) AS orders_per_customer,
	ROUND(100.0 * COUNT(*) FILTER (WHERE orders >= 2) / COUNT(*), 2) AS repeat_rate_pct
FROM customer_summary;

-- 4.2 Khách mới, khách quay lại và tỷ lệ giữ chân theo năm
-- retention_pct: % khách có giao dịch năm trước tiếp tục mua trong năm nay
WITH customer_year AS (
	SELECT DISTINCT customerkey, order_year
	FROM v_sales_detail
),
flagged AS (
	SELECT
		customerkey,
		order_year,
		MIN(order_year) OVER (PARTITION BY customerkey) AS first_year,
		LAG(order_year) OVER (PARTITION BY customerkey ORDER BY order_year) AS previous_year
	FROM customer_year
),
yearly AS (
	SELECT
		order_year,
		COUNT(*) AS active_customers,
		COUNT(*) FILTER (WHERE order_year = first_year) AS new_customers,
		COUNT(*) FILTER (WHERE order_year > first_year) AS returning_customers,
		COUNT(*) FILTER (WHERE previous_year = order_year - 1) AS retained_customers
	FROM flagged
	GROUP BY order_year
)
SELECT
	order_year,
	active_customers,
	new_customers,
	returning_customers,
	ROUND(100.0 * retained_customers
		/ LAG(active_customers) OVER (ORDER BY order_year), 1) AS retention_pct
FROM yearly
ORDER BY order_year;
-- Nhận xét: năm 2020 khách mới giảm 66.6% (2832 -> 947), tỷ lệ giữ chân giảm từ 46.6% xuống 28.5%.
-- Năm 2016 toàn bộ là khách mới do dữ liệu bắt đầu từ năm này. Năm 2021 chưa trọn năm.

-- 4.3 Mức độ tập trung doanh thu: 20% khách hàng giá trị nhất
WITH customer_revenue AS (
	SELECT customerkey, SUM(revenue) AS revenue
	FROM v_sales_detail
	GROUP BY customerkey
),
ranked AS (
	SELECT revenue, NTILE(5) OVER (ORDER BY revenue DESC) AS quintile
	FROM customer_revenue
)
SELECT
	quintile,
	COUNT(*) AS customers,
	ROUND(SUM(revenue), 2) AS revenue,
	ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS revenue_share_pct
FROM ranked
GROUP BY quintile
ORDER BY quintile;
-- Nhận xét: 20% khách hàng giá trị nhất tạo ra khoảng 55% doanh thu.

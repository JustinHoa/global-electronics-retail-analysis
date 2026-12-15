-- TÌM HIỂU CẤU TRÚC
SELECT * FROM information_schema.tables;

SELECT * 
FROM customers
LIMIT 10;

SELECT * 
FROM products
LIMIT 10;

SELECT * 
FROM stores
LIMIT 10;

SELECT * 
FROM exchange_rates
LIMIT 10;

SELECT * 
FROM sales
LIMIT 10;

-- KIỂM TRA RÀNG BUỘC
-- Các ràng buộc của khóa ngoại
SELECT COUNT(*) 
FROM sales
WHERE customerkey NOT IN 
	(SELECT customerkey 
	FROM customers);

SELECT COUNT(*)
FROM sales
WHERE productkey NOT IN 
	(SELECT productkey 
	FROM products);

SELECT COUNT(*)
FROM sales
WHERE storekey NOT IN 
	(SELECT storekey 
	FROM stores);

SELECT COUNT(*)
FROM sales AS s
LEFT JOIN exchange_rates AS e
ON s.order_date = e.date 
	AND s.currency_code = e.currency
WHERE e.currency IS NULL; 

-- Kiểm tra ràng buộc khóa chính (trùng lặp)
SELECT customerkey, COUNT(*)
FROM customers
GROUP BY customerkey
HAVING COUNT(*) > 1;

SELECT date, currency, COUNT(*)
FROM exchange_rates
GROUP BY date, currency
HAVING COUNT(*) > 1;																											

SELECT productkey, COUNT(*)
FROM products
GROUP BY productkey
HAVING COUNT(*) > 1;

SELECT order_number, line_item, COUNT(*)
FROM sales
GROUP BY order_number, line_item
HAVING COUNT(*) > 1;

SELECT storekey, COUNT(*)
FROM stores
GROUP BY storekey
HAVING COUNT(*) > 1;

-- THIẾT LẬP KHÓA CHÍNH VÀ KHÓA NGOẠI
ALTER TABLE CUSTOMERS
ADD PRIMARY KEY (CUSTOMERKEY);

ALTER TABLE EXCHANGE_RATES
ADD PRIMARY KEY (DATE, CURRENCY);

ALTER TABLE PRODUCTS
ADD PRIMARY KEY (PRODUCTKEY);

ALTER TABLE SALES
ADD PRIMARY KEY (ORDER_NUMBER, LINE_ITEM);

ALTER TABLE STORES
ADD PRIMARY KEY (STOREKEY);

ALTER TABLE SALES
ADD CONSTRAINT FK_SALES_CUSTOMERS FOREIGN KEY (CUSTOMERKEY) REFERENCES CUSTOMERS (CUSTOMERKEY),
ADD CONSTRAINT FK_SALES_EXCHANGE_RATES FOREIGN KEY (ORDER_DATE, CURRENCY_CODE) REFERENCES EXCHANGE_RATES (DATE, CURRENCY),
ADD CONSTRAINT FK_SALES_PRODUCTS FOREIGN KEY (PRODUCTKEY) REFERENCES PRODUCTS (PRODUCTKEY),
ADD CONSTRAINT FK_SALES_STORES FOREIGN KEY (STOREKEY) REFERENCES STORES (STOREKEY);

-- KHÁM PHÁ SƠ BỘ
-- Customer: số lượng, tỉ lệ nam nữ, quốc gia và độ tuổi.
SELECT gender, country, age, COUNT(DISTINCT customerkey)
FROM 
	(SELECT *, EXTRACT(YEAR FROM AGE(birthday)) AS age
	FROM customers) AS c
GROUP BY GROUPING SETS (
	(gender), (country), (age)
);
-- Nhận xét: tỉ lệ khách hàng Nam/Nữ và tỉ lệ khách hàng từ độ tuổi 24-91 có tỉ lệ khá đều nhau. 
-- tỉ lệ khách hàng theo quốc gia gần 1 nửa là từ US còn lại khá đều.

-- Exchange_rates: khoảng thời gian.
SELECT MIN(date), MAX(date)
FROM exchange_rates;
-- Nhận xét: Kéo dài từ 2015 đến 2021.

-- Products: Số lượng hàng hóa, thương hiệu và danh mục phân loại 
SELECT DISTINCT brand
FROM products;

SELECT COUNT(DISTINCT category)
FROM products;

SELECT category, subcategory, COUNT(*)
FROM products
GROUP BY ROLLUP(category, subcategory)
ORDER BY category, 3 DESC;
-- Nhận xét: có 2517 sản phẩm đến từ 11 brand, chia làm 8 loại chính.

-- Stores: Số lượng của hàng
SELECT country, COUNT(*)
FROM stores
GROUP BY country
ORDER BY 2 DESC;
-- Nhận xét: Có 66 cửa hàng với 24 cửa hàng thuộc US. Cửa hàng storekey = 0 là online.

-- Sales: Có bao nhiêu đơn hàng, trung bình mỗi đơn bán bao nhiêu sản phẩm, thời gian giao hàng trung bình.
SELECT COUNT(DISTINCT order_number), MIN(order_date), MAX(order_date)
FROM sales;

SELECT ROUND(AVG(quantities))
FROM
	(SELECT SUM(quantity) AS quantities
	FROM sales
	GROUP BY order_number); 

SELECT COUNT(delivery_date) 
FROM
(SELECT order_number, 
	MAX(order_date) AS order_date,
	MAX(delivery_date) AS delivery_date
FROM sales
GROUP BY order_number); -- 5580

SELECT COUNT(DISTINCT order_number)
FROM sales
LEFT JOIN stores
USING (storekey)
WHERE storekey = 0 AND delivery_date IS NOT NULL; -- 5580

SELECT AVG(duration)
FROM
(
SELECT MIN(delivery_date) - MAX(order_date) AS duration
FROM sales
WHERE storekey = 0
GROUP BY order_number);
-- Nhận xét: có 26326 đơn hàng được đặt từ năm 2016 đến 2021. Trung bình mỗi đơn bán được 8 sản phẩm. 
-- Tất cả các đơn hàng online đều có delivery_date. Còn các đơn hàng mua offline thì chỉ có order_date. 
-- Các đơn hàng online có thời gian giao trung bình là 4 ngày.








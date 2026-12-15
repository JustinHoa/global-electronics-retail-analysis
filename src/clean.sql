-- Kiểm tra giá trị NULL của các bảng:
SELECT 
    'SELECT ' || 
    string_agg('SUM(CASE WHEN ' || column_name || ' IS NULL THEN 1 ELSE 0 END) AS ' || column_name || '_nulls', ', ') || 
    ' FROM sales;' AS dynamic_query
FROM information_schema.columns
WHERE table_name = 'sales' AND table_schema = 'public';
-- Nhận xét: Tất cả các cột trong các bảng đều không có giá trị NULL. Ngoại trừ stores(square_meters) NULL
-- NULL với cửa hàng online. Và sales(delivery_date) NULL với các đơn hàng offline -> Hợp lí.

-- customers:
SELECT DISTINCT gender
FROM customers; 

SELECT DISTINCT zip_code
FROM customers;

SELECT DISTINCT country
FROM customers;

SELECT MIN(birthday), MAX(birthday)
FROM customers;
-- Không cần tiền xử lí

-- exchange_rates:
SELECT DISTINCT currency
FROM exchange_rates;

SELECT MIN(exchange), MAX(exchange)
FROM exchange_rates;
-- Không cần tiền xử lí

-- products: unit_price_usd và unit_cost_usd đang có giá trị là text. -> tạo 2 cột mới với giá trị numeric.
ALTER TABLE products
ADD COLUMN unit_cost NUMERIC,
ADD COLUMN unit_price NUMERIC;

UPDATE products
SET
	unit_cost = REPLACE(REPLACE(unit_cost_usd, '$', ''), ',', '')::NUMERIC,
	unit_price = REPLACE(REPLACE(unit_price_usd, '$', ''), ',', '')::NUMERIC;

SELECT MIN(unit_price), MAX(unit_price),
	MIN(unit_cost), MAX(unit_cost)
FROM products;

SELECT *
FROM products
WHERE unit_cost >= unit_price;
-- Không có sản phẩm nào có unit_cost >= unit_price, và các giá đều dương.

-- stores:
SELECT DISTINCT country
FROM stores;

SELECT MIN(square_meters), MAX(square_meters)
FROM stores;
-- Các cửa hàng đều có diện tích dương.

-- sales:
SELECT *
FROM sales
WHERE quantity <= 0;

SELECT *
FROM sales
WHERE delivery_date < order_date;
-- Không có dữ liệu nào có quantity bé hơn 0, delivery_date luôn >= order_date.

-- Tổng kết: Dữ liệu sạch, ít cần phải tiền xử lí, chỉ chuyển đổi kiểu dữ liệu của products(unit_price_usd) 
-- và products(unit_cost_usd).




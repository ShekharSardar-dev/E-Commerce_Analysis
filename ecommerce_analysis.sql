-- 1. Parent tables (import these CSVs first)
CREATE TABLE customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(100),
    customer_state VARCHAR(5)
);

CREATE TABLE sellers (
    seller_id VARCHAR(50) PRIMARY KEY,
    seller_zip_code_prefix VARCHAR(10),
    seller_city VARCHAR(100),
    seller_state VARCHAR(5)
);

CREATE TABLE category_translation (
    product_category_name VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

CREATE TABLE products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_name_lenght INT,
    product_description_lenght INT,
    product_photos_qty INT,
    product_weight_g INT,
    product_length_cm INT,
    product_height_cm INT,
    product_width_cm INT
);

-- 2. Central orders table (import second)
CREATE TABLE orders (
    order_id VARCHAR(50) PRIMARY KEY,
    customer_id VARCHAR(50) REFERENCES customers(customer_id),
    order_status VARCHAR(20),
    order_purchase_timestamp TIMESTAMP,
    order_approved_at TIMESTAMP,
    order_delivered_carrier_date TIMESTAMP,
    order_delivered_customer_date TIMESTAMP,
    order_estimated_delivery_date TIMESTAMP
);

-- 3. Child detail tables (import third)
CREATE TABLE order_items (
    order_id VARCHAR(50) REFERENCES orders(order_id),
    order_item_id INT,
    product_id VARCHAR(50) REFERENCES products(product_id),
    seller_id VARCHAR(50) REFERENCES sellers(seller_id),
    shipping_limit_date TIMESTAMP,
    price NUMERIC(10, 2),
    freight_value NUMERIC(10, 2),
    PRIMARY KEY (order_id, order_item_id)
);

CREATE TABLE order_payments (
    order_id VARCHAR(50) REFERENCES orders(order_id),
    payment_sequential INT,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value NUMERIC(10, 2)
);

CREATE TABLE order_reviews (
    review_id VARCHAR(50),
    order_id VARCHAR(50) REFERENCES orders(order_id),
    review_score INT,
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date TIMESTAMP,
    review_answer_timestamp TIMESTAMP
);

SELECT 'customers' AS tbl, COUNT(*) FROM customers
UNION ALL SELECT 'sellers', COUNT(*) FROM sellers
UNION ALL SELECT 'category_translation', COUNT(*) FROM category_translation
UNION ALL SELECT 'products', COUNT(*) FROM products
UNION ALL SELECT 'orders', COUNT(*) FROM orders
UNION ALL SELECT 'order_items', COUNT(*) FROM order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM order_reviews;

SELECT COUNT(*) FROM orders;
SELECT COUNT(*) FROM customers;
SELECT COUNT(*) FROM order_items;

SELECT order_status, COUNT(*)
FROM orders
GROUP BY order_status
ORDER BY COUNT(*) DESC;

SELECT payment_type, COUNT(*)
FROM order_payments
GROUP BY payment_type
ORDER BY COUNT(*) DESC;

-- All SQL Question Querys:

-- 1. Display the total number of orders
SELECT COUNT(DISTINCT order_id) AS total_orders
FROM orders;

-- 2. Display the total number of customer records and the total number of unique customers
SELECT 
    COUNT(customer_id) AS total_customer_records,
    COUNT(DISTINCT customer_unique_id) AS total_unique_customers
FROM customers;

-- 3. Count orders by order_status
SELECT 
    order_status, 
    COUNT(*) AS order_count
FROM orders
GROUP BY order_status
ORDER BY order_count DESC;

-- 4. Calculate product sales value using the price column in order_items (excludes freight)
SELECT ROUND(SUM(price), 2) AS total_product_sales_brl
FROM order_items;

-- 5. Calculate total freight value using freight_value
SELECT ROUND(SUM(freight_value), 2) AS total_freight_brl
FROM order_items;

-- 6. Find the 10 product categories with the highest sales value (using English names)
SELECT 
    COALESCE(ct.product_category_name_english, p.product_category_name, 'Uncategorized') AS category,
    ROUND(SUM(oi.price), 2) AS total_sales_brl
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY total_sales_brl DESC
LIMIT 10;

-- 7. Calculate monthly order count using order_purchase_timestamp
SELECT 
    DATE_TRUNC('month', order_purchase_timestamp) AS order_month,
    COUNT(DISTINCT order_id) AS order_count
FROM orders
GROUP BY 1
ORDER BY 1;

-- 8. Find the most frequently used payment_type
SELECT 
    payment_type, 
    COUNT(*) AS usage_count
FROM order_payments
GROUP BY payment_type
ORDER BY usage_count DESC;

-- 9. Calculate payment value by payment_type
SELECT 
    payment_type, 
    ROUND(SUM(payment_value), 2) AS total_payment_brl
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_brl DESC;

-- 10. Calculate the average review_score for each product category
SELECT 
    COALESCE(ct.product_category_name_english, p.product_category_name, 'Uncategorized') AS category,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    COUNT(r.review_id) AS review_count
FROM order_reviews r
JOIN orders o ON r.order_id = o.order_id
JOIN order_items oi ON o.order_id = oi.order_id
JOIN products p ON oi.product_id = p.product_id
LEFT JOIN category_translation ct ON p.product_category_name = ct.product_category_name
GROUP BY 1
ORDER BY avg_review_score DESC;

-- 11. Find customers who have placed more than one order, using customer_unique_id
SELECT 
    c.customer_unique_id,
    COUNT(DISTINCT o.order_id) AS order_count
FROM customers c
JOIN orders o ON c.customer_id = o.customer_id
GROUP BY c.customer_unique_id
HAVING COUNT(DISTINCT o.order_id) > 1
ORDER BY order_count DESC;

-- 12. Calculate average delivery time in days for delivered orders
SELECT 
    ROUND(AVG(EXTRACT(EPOCH FROM (order_delivered_customer_date - order_purchase_timestamp)) / 86400), 2) AS avg_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;

-- 13. Count orders delivered later than the estimated delivery date
SELECT COUNT(*) AS late_delivered_orders
FROM orders
WHERE order_delivered_customer_date IS NOT NULL
  AND order_estimated_delivery_date IS NOT NULL
  AND order_delivered_customer_date > order_estimated_delivery_date;

-- 14. Find the top 10 sellers by item sales value
SELECT 
    seller_id,
    ROUND(SUM(price), 2) AS total_sales_brl,
    COUNT(*) AS items_sold
FROM order_items
GROUP BY seller_id
ORDER BY total_sales_brl DESC
LIMIT 10;
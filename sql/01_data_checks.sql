-- ============================================================
-- STEP 1: DATA CHECKS
-- Goal: make sure the data can be trusted before analysing it.
-- Run data/tata1mg_db.sql first to create the database.
-- ============================================================
USE tata1mg_db;

-- Check 1: How many rows are in each table?
SELECT 'cities' AS table_name, COUNT(*) AS total_rows FROM cities
UNION ALL SELECT 'customers',     COUNT(*) FROM customers
UNION ALL SELECT 'products',      COUNT(*) FROM products
UNION ALL SELECT 'orders',        COUNT(*) FROM orders
UNION ALL SELECT 'order_items',   COUNT(*) FROM order_items
UNION ALL SELECT 'lab_tests',     COUNT(*) FROM lab_tests
UNION ALL SELECT 'phlebotomists', COUNT(*) FROM phlebotomists
UNION ALL SELECT 'lab_bookings',  COUNT(*) FROM lab_bookings
UNION ALL SELECT 'consultations', COUNT(*) FROM consultations;

-- Check 2: Which dates does the data cover?
SELECT MIN(order_datetime) AS first_order,
       MAX(order_datetime) AS last_order
FROM orders;

-- Check 3: Does every order_value equal the total of its fulfilled items?
-- Expected answer: 0 mismatches
WITH item_total AS (
    SELECT order_id, SUM(quantity * unit_price) AS items_value
    FROM order_items
    WHERE item_status = 'Fulfilled'
    GROUP BY order_id
)
SELECT COUNT(*) AS mismatched_orders
FROM orders o
LEFT JOIN item_total i ON i.order_id = o.order_id
WHERE ABS(o.order_value - COALESCE(i.items_value, 0)) > 0.01;

-- Check 4: Did anyone order before they signed up?
-- Expected answer: 0
SELECT COUNT(*) AS orders_before_signup
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
WHERE DATE(o.order_datetime) < cu.signup_date;

-- Check 5: Is the delivery time missing only for cancelled orders?
-- Expected answer: only Cancelled has missing delivery times
SELECT order_status,
       COUNT(*) AS orders,
       SUM(delivered_datetime IS NULL) AS missing_delivery_time
FROM orders
GROUP BY order_status;

-- Check 6: Are customer names unique?
-- They are not, so every query groups customers by customer_id, not by name.
SELECT COUNT(*) AS customers,
       COUNT(DISTINCT customer_name) AS different_names
FROM customers;

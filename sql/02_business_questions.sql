-- ============================================================
-- STEP 2: 8 BUSINESS QUESTIONS
-- Rules used in every query:
--   Revenue = orders with status 'Delivered' only.
--   Last date is written as < '2026-11-01' (not <= '2026-10-31'),
--   because <= '2026-10-31' stops at midnight and loses that whole day.
-- ============================================================
USE tata1mg_db;

-- Q1. How did the business do in October 2026?
-- Skills: COUNT, SUM, AVG, CASE, date filter
SELECT COUNT(*) AS total_orders,
       SUM(order_status = 'Delivered') AS delivered_orders,
       SUM(CASE WHEN order_status = 'Delivered' THEN order_value END) AS revenue,
       ROUND(AVG(CASE WHEN order_status = 'Delivered' THEN order_value END), 2) AS avg_order_value
FROM orders
WHERE order_datetime >= '2026-10-01'
  AND order_datetime <  '2026-11-01';

-- Q2. Which 10 cities bring the most orders?
-- Skills: JOIN, GROUP BY, window SUM() OVER ()
SELECT c.city_name,
       COUNT(*) AS orders,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_all_orders
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN cities c     ON c.city_id = cu.city_id
GROUP BY c.city_name
ORDER BY orders DESC
LIMIT 10;

-- Q3. Which cities break the 60-minute express delivery promise?
-- Skills: CTE, TIMESTAMPDIFF, conditional SUM
WITH express_orders AS (
    SELECT c.city_name,
           TIMESTAMPDIFF(MINUTE, o.order_datetime, o.delivered_datetime) AS minutes_taken
    FROM orders o
    JOIN customers cu ON cu.customer_id = o.customer_id
    JOIN cities c     ON c.city_id = cu.city_id
    WHERE o.delivery_type = 'Express'
      AND o.delivered_datetime IS NOT NULL
)
SELECT city_name,
       COUNT(*) AS express_orders,
       SUM(minutes_taken > 60) AS late_orders,
       ROUND(100 * SUM(minutes_taken > 60) / COUNT(*), 2) AS late_pct
FROM express_orders
GROUP BY city_name
ORDER BY late_pct DESC;

-- Q4. Fever & Cold sales, Sep-Oct 2026 vs Sep-Oct 2025: all India or one region?
-- Skills: 5-table JOIN, CASE inside SUM, year-on-year growth
WITH season AS (
    SELECT c.region,
           SUM(CASE WHEN YEAR(o.order_datetime) = 2025 THEN oi.quantity * oi.unit_price ELSE 0 END) AS sales_2025,
           SUM(CASE WHEN YEAR(o.order_datetime) = 2026 THEN oi.quantity * oi.unit_price ELSE 0 END) AS sales_2026
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p     ON p.product_id = oi.product_id
    JOIN customers cu   ON cu.customer_id = o.customer_id
    JOIN cities c       ON c.city_id = cu.city_id
    WHERE p.category = 'Fever & Cold'
      AND oi.item_status = 'Fulfilled'
      AND o.order_status = 'Delivered'
      AND MONTH(o.order_datetime) IN (9, 10)
    GROUP BY c.region
)
SELECT region, sales_2025, sales_2026,
       ROUND(100 * (sales_2026 - sales_2025) / sales_2025, 1) AS growth_pct
FROM season
ORDER BY growth_pct DESC;

-- Q5. Where and when did fever test bookings jump by more than 50% in a week?
-- Skills: YEARWEEK, LAG, PARTITION BY. Weeks with under 15 bookings are ignored.
WITH weekly AS (
    SELECT c.city_name,
           YEARWEEK(b.booking_datetime, 3) AS year_week,
           COUNT(*) AS bookings
    FROM lab_bookings b
    JOIN lab_tests t      ON t.test_id = b.test_id
    JOIN phlebotomists ph ON ph.phlebotomist_id = b.phlebotomist_id
    JOIN cities c         ON c.city_id = ph.city_id
    WHERE t.test_category = 'Fever Panel'
      AND b.booking_datetime >= '2026-08-01'
    GROUP BY c.city_name, year_week
),
compared AS (
    SELECT city_name, year_week, bookings,
           LAG(bookings) OVER (PARTITION BY city_name ORDER BY year_week) AS previous_week
    FROM weekly
)
SELECT city_name, year_week, previous_week, bookings,
       ROUND(100 * (bookings - previous_week) / previous_week, 1) AS growth_pct
FROM compared
WHERE bookings >= 15
  AND bookings > 1.5 * previous_week
ORDER BY year_week, city_name;

-- Q6. Which fever medicines ran out in Sep-Oct 2026, and where?
-- Skills: multi-table JOIN, COUNT(DISTINCT), HAVING
SELECT c.city_name,
       p.product_name,
       COUNT(DISTINCT oi.order_id) AS orders_affected,
       SUM(oi.quantity) AS units_lost
FROM order_items oi
JOIN orders o     ON o.order_id = oi.order_id
JOIN products p   ON p.product_id = oi.product_id
JOIN customers cu ON cu.customer_id = o.customer_id
JOIN cities c     ON c.city_id = cu.city_id
WHERE oi.item_status = 'Out of Stock'
  AND p.category = 'Fever & Cold'
  AND o.order_datetime >= '2026-09-01'
  AND o.order_datetime <  '2026-11-01'
GROUP BY c.city_name, p.product_name
HAVING orders_affected >= 5
ORDER BY orders_affected DESC;

-- Q7. Who are the top 3 phlebotomists in each city (ties included)?
-- Skills: DENSE_RANK, PARTITION BY
WITH performance AS (
    SELECT c.city_name, ph.phlebotomist_id, ph.phlebotomist_name,
           SUM(b.collection_status = 'Collected') AS collected,
           SUM(b.collection_status = 'Missed') AS missed
    FROM lab_bookings b
    JOIN phlebotomists ph ON ph.phlebotomist_id = b.phlebotomist_id
    JOIN cities c         ON c.city_id = ph.city_id
    GROUP BY c.city_name, ph.phlebotomist_id, ph.phlebotomist_name
),
ranked AS (
    SELECT city_name, phlebotomist_name, collected, missed,
           DENSE_RANK() OVER (PARTITION BY city_name ORDER BY collected DESC) AS city_rank
    FROM performance
)
SELECT city_name, city_rank, phlebotomist_name, collected, missed
FROM ranked
WHERE city_rank <= 3
ORDER BY city_name, city_rank, phlebotomist_name;

-- Q8. How often do customers switch to a cheaper generic, and what do they save?
-- Skills: joining the products table twice, LEFT JOIN
SELECT bought.category,
       COUNT(*) AS total_items,
       SUM(oi.substituted_from_product_id IS NOT NULL) AS switched_items,
       ROUND(100 * SUM(oi.substituted_from_product_id IS NOT NULL) / COUNT(*), 2) AS switched_pct,
       COALESCE(SUM((original.selling_price - oi.unit_price) * oi.quantity), 0) AS customer_savings
FROM order_items oi
JOIN products bought        ON bought.product_id = oi.product_id
LEFT JOIN products original ON original.product_id = oi.substituted_from_product_id
WHERE oi.item_status = 'Fulfilled'
GROUP BY bought.category
ORDER BY customer_savings DESC;

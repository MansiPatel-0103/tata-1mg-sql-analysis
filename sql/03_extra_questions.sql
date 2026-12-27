-- ============================================================
-- STEP 3: 8 EXTRA QUESTIONS
-- Q9-Q13: practice questions from the project brief.
-- Q14-Q16: extra questions added for this project.
-- ============================================================
USE tata1mg_db;

-- Q9. At what time of day is Pune's express delivery slowest?
-- Skills: HOUR, CASE to make time groups
WITH pune AS (
    SELECT HOUR(o.order_datetime) AS order_hour,
           TIMESTAMPDIFF(MINUTE, o.order_datetime, o.delivered_datetime) AS minutes_taken
    FROM orders o
    JOIN customers cu ON cu.customer_id = o.customer_id
    JOIN cities c     ON c.city_id = cu.city_id
    WHERE c.city_name = 'Pune'
      AND o.delivery_type = 'Express'
      AND o.delivered_datetime IS NOT NULL
)
SELECT CASE WHEN order_hour BETWEEN 6  AND 11 THEN '1. Morning (6am-12pm)'
            WHEN order_hour BETWEEN 12 AND 17 THEN '2. Afternoon (12pm-6pm)'
            WHEN order_hour BETWEEN 18 AND 21 THEN '3. Evening (6pm-10pm)'
            ELSE '4. Night (10pm-6am)' END AS time_of_day,
       COUNT(*) AS express_orders,
       ROUND(AVG(minutes_taken), 1) AS avg_minutes,
       ROUND(100 * SUM(minutes_taken > 60) / COUNT(*), 1) AS late_pct
FROM pune
GROUP BY time_of_day
ORDER BY time_of_day;

-- Q10. Which acquisition channel brings the highest average order value?
-- Skills: JOIN, AVG, COUNT(DISTINCT)
SELECT cu.acquisition_channel,
       COUNT(DISTINCT cu.customer_id) AS customers,
       SUM(o.order_value) AS revenue,
       ROUND(AVG(o.order_value), 2) AS avg_order_value
FROM orders o
JOIN customers cu ON cu.customer_id = o.customer_id
WHERE o.order_status = 'Delivered'
GROUP BY cu.acquisition_channel
ORDER BY avg_order_value DESC;

-- Q11. Which 5 lab tests have the most missed or rescheduled collections?
-- Skills: conditional SUM, percentage, LIMIT
SELECT t.test_name,
       COUNT(*) AS bookings,
       SUM(b.collection_status = 'Missed') AS missed,
       SUM(b.collection_status = 'Rescheduled') AS rescheduled,
       ROUND(100 * SUM(b.collection_status <> 'Collected') / COUNT(*), 1) AS problem_pct
FROM lab_bookings b
JOIN lab_tests t ON t.test_id = b.test_id
GROUP BY t.test_name
ORDER BY problem_pct DESC
LIMIT 5;

-- Q12. How many regular diabetes customers placed no order in October 2026?
-- Regular = 3 or more delivered orders containing a diabetes medicine.
-- Skills: HAVING, NOT EXISTS
WITH regular_customers AS (
    SELECT o.customer_id
    FROM orders o
    JOIN order_items oi ON oi.order_id = o.order_id
    JOIN products p     ON p.product_id = oi.product_id
    WHERE p.category = 'Diabetes'
      AND oi.item_status = 'Fulfilled'
      AND o.order_status = 'Delivered'
    GROUP BY o.customer_id
    HAVING COUNT(DISTINCT o.order_id) >= 3
),
checked AS (
    SELECT r.customer_id,
           NOT EXISTS (SELECT 1
                       FROM orders o
                       WHERE o.customer_id = r.customer_id
                         AND o.order_datetime >= '2026-10-01'
                         AND o.order_datetime <  '2026-11-01') AS no_october_order
    FROM regular_customers r
)
SELECT COUNT(*) AS regular_diabetes_customers,
       SUM(no_october_order) AS no_october_order,
       ROUND(100 * SUM(no_october_order) / COUNT(*), 1) AS no_october_order_pct
FROM checked;

-- Q13. Are cash on delivery (COD) orders cancelled more than UPI or card orders?
-- Skills: GROUP BY, percentage
SELECT payment_mode,
       COUNT(*) AS orders,
       SUM(order_status = 'Cancelled') AS cancelled,
       ROUND(100 * SUM(order_status = 'Cancelled') / COUNT(*), 2) AS cancelled_pct
FROM orders
GROUP BY payment_mode
ORDER BY cancelled_pct DESC;

-- Q14. How fast is each business growing? (Jan-Oct 2026 vs Jan-Oct 2025)
-- Only Jan-Oct is compared because 2026 data ends in October.
-- Skills: UNION ALL, year-on-year growth
WITH all_revenue AS (
    SELECT 'Pharmacy' AS business, order_datetime AS sale_date, order_value AS amount
    FROM orders WHERE order_status = 'Delivered'
    UNION ALL
    SELECT 'Lab tests', booking_datetime, booking_amount
    FROM lab_bookings WHERE collection_status = 'Collected'
    UNION ALL
    SELECT 'Doctor consults', consult_datetime, fee
    FROM consultations WHERE consult_status = 'Completed'
),
yearly AS (
    SELECT business,
           SUM(CASE WHEN YEAR(sale_date) = 2025 THEN amount ELSE 0 END) AS revenue_2025,
           SUM(CASE WHEN YEAR(sale_date) = 2026 THEN amount ELSE 0 END) AS revenue_2026
    FROM all_revenue
    WHERE MONTH(sale_date) <= 10
    GROUP BY business
)
SELECT business, revenue_2025, revenue_2026,
       ROUND(100 * (revenue_2026 - revenue_2025) / revenue_2025, 1) AS growth_pct
FROM yearly
ORDER BY revenue_2026 DESC;

-- Q15. How much pharmacy revenue comes from the top 10% of customers?
-- Skills: NTILE, window SUM() OVER ()
WITH customer_revenue AS (
    SELECT customer_id, SUM(order_value) AS revenue
    FROM orders
    WHERE order_status = 'Delivered'
    GROUP BY customer_id
),
grouped AS (
    SELECT revenue,
           NTILE(10) OVER (ORDER BY revenue DESC, customer_id) AS customer_group
    FROM customer_revenue
)
SELECT customer_group,
       COUNT(*) AS customers,
       SUM(revenue) AS revenue,
       ROUND(100 * SUM(revenue) / SUM(SUM(revenue)) OVER (), 1) AS pct_of_revenue
FROM grouped
GROUP BY customer_group
ORDER BY customer_group;

-- Q16. How many customers use one, two or all three services?
-- Skills: EXISTS, adding true/false values
WITH service_use AS (
    SELECT cu.customer_id,
           EXISTS (SELECT 1 FROM orders o        WHERE o.customer_id = cu.customer_id)
         + EXISTS (SELECT 1 FROM lab_bookings b  WHERE b.customer_id = cu.customer_id)
         + EXISTS (SELECT 1 FROM consultations x WHERE x.customer_id = cu.customer_id) AS services_used
    FROM customers cu
)
SELECT services_used,
       COUNT(*) AS customers,
       ROUND(100 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS pct_of_customers
FROM service_use
GROUP BY services_used
ORDER BY services_used;

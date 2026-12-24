-- Задержки доставки, Olist (SQLite)
-- опоздал = доставлен позже order_estimated_delivery_date

-- 1. Доля опоздавших заказов
SELECT
    COUNT(*) AS delivered_orders,
    SUM(date(order_delivered_customer_date) > date(order_estimated_delivery_date)) AS late_orders,
    ROUND(100.0 * SUM(date(order_delivered_customer_date) > date(order_estimated_delivery_date)) / COUNT(*), 1) AS late_pct
FROM orders
WHERE order_status = 'delivered'
  AND order_delivered_customer_date IS NOT NULL;

-- 2. Оценки: опоздавшие vs вовремя
WITH review_per_order AS (
    SELECT order_id, AVG(CAST(review_score AS REAL)) AS score
    FROM order_reviews
    GROUP BY order_id
),
delivered AS (
    SELECT
        o.order_id,
        CASE WHEN date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date)
             THEN 'late' ELSE 'on_time' END AS delivery_group
    FROM orders o
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
)
SELECT
    d.delivery_group,
    COUNT(*) AS orders_with_review,
    ROUND(AVG(r.score), 2) AS avg_score,
    ROUND(100.0 * SUM(r.score <= 2) / COUNT(*), 1) AS low_score_pct
FROM delivered d
JOIN review_per_order r ON r.order_id = d.order_id
GROUP BY d.delivery_group;

-- 3. Топ-5 штатов по доле опозданий (от 1000 заказов)
SELECT
    c.customer_state AS state,
    COUNT(*) AS delivered_orders,
    ROUND(100.0 * SUM(date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date)) / COUNT(*), 1) AS late_pct
FROM orders o
JOIN customers c ON c.customer_id = o.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
HAVING COUNT(*) >= 1000
ORDER BY late_pct DESC
LIMIT 5;

-- 4. Продавец отгрузил позже shipping_limit_date -> опаздывает ли заказ чаще?
WITH limits AS (
    SELECT order_id, MAX(shipping_limit_date) AS shipping_limit
    FROM order_items
    GROUP BY order_id
)
SELECT
    CASE WHEN o.order_delivered_carrier_date > l.shipping_limit
         THEN 'seller_shipped_late' ELSE 'seller_shipped_on_time' END AS seller_group,
    COUNT(*) AS delivered_orders,
    ROUND(100.0 * SUM(date(o.order_delivered_customer_date) > date(o.order_estimated_delivery_date)) / COUNT(*), 1) AS late_pct
FROM orders o
JOIN limits l ON l.order_id = o.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
  AND o.order_delivered_carrier_date IS NOT NULL
GROUP BY seller_group;

-- 5. Застрявшие заказы: не доставлены, не отменены, просрочка > 30 дней
--    (считаю от последней даты в данных)
WITH last_date AS (
    SELECT MAX(order_purchase_timestamp) AS max_ts FROM orders
)
SELECT
    o.order_status,
    COUNT(*) AS stuck_orders
FROM orders o, last_date
WHERE o.order_status NOT IN ('delivered', 'canceled', 'unavailable')
  AND julianday(last_date.max_ts) - julianday(o.order_estimated_delivery_date) > 30
GROUP BY o.order_status
ORDER BY stuck_orders DESC;

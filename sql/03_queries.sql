-- SQL Sales Analysis: ten business questions
-- Fictional demonstration data only; amounts are in PKR.
-- Every revenue/profit query filters to completed orders, so the
-- three cancelled orders in the seed data never inflate the results.
-- Revenue  = quantity * unit_price_pkr
-- Profit   = quantity * (unit_price_pkr - unit_cost_pkr)

-- Query 01: Headline KPIs
-- Business question: How did the business perform overall in 2026?
-- Techniques: JOIN, aggregation, COUNT(DISTINCT ...), ROUND.
SELECT
    COUNT(DISTINCT o.order_id)              AS completed_orders,
    COUNT(DISTINCT o.customer_id)           AS ordering_customers,
    SUM(oi.quantity)                        AS units_sold,
    SUM(oi.quantity * oi.unit_price_pkr)    AS revenue_pkr,
    SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
                                            AS profit_pkr,
    ROUND(100.0 * SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
          / SUM(oi.quantity * oi.unit_price_pkr), 1)
                                            AS profit_margin_pct,
    ROUND(1.0 * SUM(oi.quantity * oi.unit_price_pkr)
          / COUNT(DISTINCT o.order_id))     AS avg_order_value_pkr
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed';

-- Query 02: Revenue and profit by region
-- Business question: Which regions drive revenue and profit?
-- Techniques: JOIN across three tables, GROUP BY, ORDER BY.
SELECT
    c.region,
    COUNT(DISTINCT o.order_id)              AS orders,
    SUM(oi.quantity * oi.unit_price_pkr)    AS revenue_pkr,
    SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
                                            AS profit_pkr,
    ROUND(100.0 * SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
          / SUM(oi.quantity * oi.unit_price_pkr), 1)
                                            AS profit_margin_pct
FROM orders AS o
JOIN customers   AS c  ON c.customer_id = o.customer_id
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed'
GROUP BY c.region
ORDER BY revenue_pkr DESC;

-- Query 03: Category performance and revenue share
-- Business question: How much does each category contribute?
-- Techniques: CTE, window function SUM(...) OVER ().
WITH category_sales AS (
    SELECT
        p.category,
        SUM(oi.quantity)                    AS units_sold,
        SUM(oi.quantity * oi.unit_price_pkr) AS revenue_pkr,
        SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
                                            AS profit_pkr
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    JOIN products    AS p  ON p.product_id = oi.product_id
    WHERE o.status = 'completed'
    GROUP BY p.category
)
SELECT
    category,
    units_sold,
    revenue_pkr,
    profit_pkr,
    ROUND(100.0 * revenue_pkr / SUM(revenue_pkr) OVER (), 1)
                                            AS revenue_share_pct
FROM category_sales
ORDER BY revenue_pkr DESC;

-- Query 04: Monthly revenue trend with month-on-month growth
-- Business question: Is revenue growing month by month?
-- Techniques: CTE, STRFTIME, window function LAG.
WITH monthly AS (
    SELECT
        STRFTIME('%Y-%m', o.order_date)     AS month,
        COUNT(DISTINCT o.order_id)          AS orders,
        SUM(oi.quantity * oi.unit_price_pkr) AS revenue_pkr
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    WHERE o.status = 'completed'
    GROUP BY month
)
SELECT
    month,
    orders,
    revenue_pkr,
    LAG(revenue_pkr) OVER (ORDER BY month)  AS prev_month_revenue_pkr,
    ROUND(100.0 * (revenue_pkr - LAG(revenue_pkr) OVER (ORDER BY month))
          / LAG(revenue_pkr) OVER (ORDER BY month), 1)
                                            AS growth_pct
FROM monthly
ORDER BY month;

-- Query 05: Top five products by revenue
-- Business question: Which products earn the most?
-- Techniques: JOIN, GROUP BY, window function RANK, LIMIT.
SELECT
    RANK() OVER (ORDER BY SUM(oi.quantity * oi.unit_price_pkr) DESC)
                                            AS revenue_rank,
    p.product_name,
    p.category,
    SUM(oi.quantity)                        AS units_sold,
    SUM(oi.quantity * oi.unit_price_pkr)    AS revenue_pkr,
    SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
                                            AS profit_pkr
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
JOIN products    AS p  ON p.product_id = oi.product_id
WHERE o.status = 'completed'
GROUP BY p.product_id, p.product_name, p.category
ORDER BY revenue_pkr DESC
LIMIT 5;

-- Query 06: Sales channel performance with a margin label
-- Business question: Which channels sell well, and how profitable
-- is each one?
-- Techniques: GROUP BY, CASE expression.
SELECT
    o.channel,
    COUNT(DISTINCT o.order_id)              AS orders,
    SUM(oi.quantity * oi.unit_price_pkr)    AS revenue_pkr,
    ROUND(100.0 * SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
          / SUM(oi.quantity * oi.unit_price_pkr), 1)
                                            AS profit_margin_pct,
    CASE
        WHEN 100.0 * SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
             / SUM(oi.quantity * oi.unit_price_pkr) >= 42
            THEN 'Strong margin'
        WHEN 100.0 * SUM(oi.quantity * (oi.unit_price_pkr - oi.unit_cost_pkr))
             / SUM(oi.quantity * oi.unit_price_pkr) >= 38
            THEN 'Healthy margin'
        ELSE 'Watch margin'
    END                                     AS margin_label
FROM orders AS o
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed'
GROUP BY o.channel
ORDER BY revenue_pkr DESC;

-- Query 07: Top repeat customers and spending tier
-- Business question: Who are our most valuable repeat customers?
-- Techniques: GROUP BY, HAVING, CASE expression, LIMIT.
SELECT
    c.full_name,
    c.city,
    c.segment,
    COUNT(DISTINCT o.order_id)              AS orders,
    SUM(oi.quantity * oi.unit_price_pkr)    AS lifetime_spend_pkr,
    CASE
        WHEN SUM(oi.quantity * oi.unit_price_pkr) >= 150000 THEN 'Gold'
        WHEN SUM(oi.quantity * oi.unit_price_pkr) >= 75000  THEN 'Silver'
        ELSE 'Bronze'
    END                                     AS spending_tier
FROM orders AS o
JOIN customers   AS c  ON c.customer_id = o.customer_id
JOIN order_items AS oi ON oi.order_id = o.order_id
WHERE o.status = 'completed'
GROUP BY c.customer_id, c.full_name, c.city, c.segment
HAVING COUNT(DISTINCT o.order_id) >= 2
ORDER BY lifetime_spend_pkr DESC
LIMIT 10;

-- Query 08: Customers who have never completed an order
-- Business question: Which registered customers have not bought yet,
-- so marketing could follow up?
-- Techniques: LEFT JOIN with IS NULL (anti-join pattern).
SELECT
    c.customer_id,
    c.full_name,
    c.city,
    c.region,
    c.joined_date
FROM customers AS c
LEFT JOIN orders AS o
       ON o.customer_id = c.customer_id
      AND o.status = 'completed'
WHERE o.order_id IS NULL
ORDER BY c.joined_date;

-- Query 09: Products earning above the average product revenue
-- Business question: Which products perform above average?
-- Techniques: CTE, scalar subquery with AVG.
WITH product_revenue AS (
    SELECT
        p.product_name,
        p.category,
        SUM(oi.quantity * oi.unit_price_pkr) AS revenue_pkr
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    JOIN products    AS p  ON p.product_id = oi.product_id
    WHERE o.status = 'completed'
    GROUP BY p.product_id, p.product_name, p.category
)
SELECT
    product_name,
    category,
    revenue_pkr,
    (SELECT ROUND(AVG(revenue_pkr)) FROM product_revenue)
                                            AS avg_product_revenue_pkr
FROM product_revenue
WHERE revenue_pkr > (SELECT AVG(revenue_pkr) FROM product_revenue)
ORDER BY revenue_pkr DESC;

-- Query 10: Best-selling product in each category
-- Business question: What is the leading product in every category?
-- Techniques: CTE, window function ROW_NUMBER with PARTITION BY.
WITH ranked_products AS (
    SELECT
        p.category,
        p.product_name,
        SUM(oi.quantity)                    AS units_sold,
        SUM(oi.quantity * oi.unit_price_pkr) AS revenue_pkr,
        ROW_NUMBER() OVER (
            PARTITION BY p.category
            ORDER BY SUM(oi.quantity * oi.unit_price_pkr) DESC
        )                                   AS rank_in_category
    FROM orders AS o
    JOIN order_items AS oi ON oi.order_id = o.order_id
    JOIN products    AS p  ON p.product_id = oi.product_id
    WHERE o.status = 'completed'
    GROUP BY p.category, p.product_id, p.product_name
)
SELECT
    category,
    product_name AS best_product,
    units_sold,
    revenue_pkr
FROM ranked_products
WHERE rank_in_category = 1
ORDER BY revenue_pkr DESC;

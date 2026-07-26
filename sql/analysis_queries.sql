USE ecommerce_sales;

-- ==========================================================
-- 1. total revenue + num products per category
-- (basically the leaderboard question)
-- ==========================================================
SELECT
    p.category,
    COUNT(DISTINCT p.product_id) AS num_products,
    ROUND(SUM(ms.revenue), 2) AS total_revenue,
    ROUND(AVG(p.price), 2) AS avg_price
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY p.category
ORDER BY total_revenue DESC;


-- ==========================================================
-- 2. top 5 products per category by revenue
-- used window function here instead of a subquery + limit
-- ==========================================================
CREATE VIEW product_revenue AS
SELECT
    p.product_id,
    p.product_name,
    p.category,
    SUM(ms.revenue) AS total_revenue
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY p.product_id, p.product_name, p.category;

SELECT *
FROM (
    SELECT
        product_id,
        product_name,
        category,
        total_revenue,
        RANK() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS rank_in_cat
    FROM product_revenue
) ranked
WHERE rank_in_cat <= 5
ORDER BY category, rank_in_cat;


-- ==========================================================
-- 3. price band performance
-- checking if higher priced stuff actually earns more per product
-- ==========================================================
SELECT
    CASE
        WHEN p.price < 100 THEN '1. Budget (<$100)'
        WHEN p.price < 250 THEN '2. Mid ($100-249)'
        WHEN p.price < 400 THEN '3. Premium ($250-399)'
        ELSE '4. Luxury ($400+)'
    END AS price_band,
    COUNT(DISTINCT p.product_id) AS num_products,
    ROUND(SUM(ms.revenue) / COUNT(DISTINCT p.product_id), 2) AS avg_revenue_per_product
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY price_band
ORDER BY price_band;


-- ==========================================================
-- 4. review score tiers vs avg revenue
-- this is basically checking if reviews even matter for revenue
-- ==========================================================
SELECT
    CASE
        WHEN p.review_score < 2 THEN 'Poor'
        WHEN p.review_score < 3 THEN 'Average'
        WHEN p.review_score < 4 THEN 'Good'
        ELSE 'Excellent'
    END AS review_tier,
    COUNT(DISTINCT p.product_id) AS num_products,
    ROUND(AVG(pr.total_revenue), 2) AS avg_revenue
FROM products p
JOIN product_revenue pr ON p.product_id = pr.product_id
GROUP BY review_tier;


-- ==========================================================
-- 5. monthly revenue trend (seasonality, company wide)
-- ==========================================================
SELECT
    month,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM monthly_sales
GROUP BY month
ORDER BY month;


-- ==========================================================
-- 6. top 10 and bottom 10 products overall
-- did 2 separate queries here, could prob combine with union but this is easier to read
-- ==========================================================
-- top 10
SELECT product_id, product_name, category, total_revenue
FROM product_revenue
ORDER BY total_revenue DESC
LIMIT 10;

-- bottom 10
SELECT product_id, product_name, category, total_revenue
FROM product_revenue
ORDER BY total_revenue ASC
LIMIT 10;


-- ==========================================================
-- 7. per category seasonality (which month is best for each category)
-- ==========================================================
SELECT
    p.category,
    ms.month,
    ROUND(SUM(ms.revenue), 2) AS category_month_revenue
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY p.category, ms.month
ORDER BY p.category, category_month_revenue DESC;


-- ==========================================================
-- 8. quick sanity check - avg units sold per month per category
-- just to see if any category is randomly underperforming on volume
-- ==========================================================
SELECT
    p.category,
    ROUND(AVG(ms.units_sold), 2) AS avg_units_per_month
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY p.category
ORDER BY avg_units_per_month DESC;

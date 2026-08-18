-- =========================================================
-- REVENUE & SALES PERFORMANCE
-- =========================================================

-- 1. Monthly revenue
SELECT
    d.year,
    d.month,
    d.month_name,
    ROUND(SUM(f.net_sales), 2) AS revenue,
    COUNT(DISTINCT f.order_id) AS orders,
    SUM(f.quantity) AS units_sold,
    ROUND(
        SUM(f.net_sales)
        / NULLIF(COUNT(DISTINCT f.order_id), 0),
        2
    ) AS average_order_value
FROM warehouse.fact_sales f
JOIN warehouse.dim_date d
    ON d.date_key = f.date_key
WHERE f.order_status = 'completed'
GROUP BY
    d.year,
    d.month,
    d.month_name
ORDER BY
    d.year,
    d.month;


-- 2. Month-over-month revenue growth
WITH monthly_revenue AS (

    SELECT
        d.year,
        d.month,
        DATE_TRUNC(
            'month',
            d.full_date
        ) AS month,
        SUM(f.net_sales) AS revenue
    FROM warehouse.fact_sales f
    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key
    WHERE f.order_status = 'completed'
    GROUP BY
        d.year,
        d.month,
        DATE_TRUNC(
            'month',
            d.full_date
        )
),

growth AS (

    SELECT
        month,
        revenue,

        LAG(revenue) OVER (
            ORDER BY month
        ) AS previous_month_revenue

    FROM monthly_revenue
)

SELECT
    month,
    ROUND(revenue, 2) AS revenue,
    ROUND(previous_month_revenue, 2)
        AS previous_month_revenue,

    ROUND(
        100.0
        * (revenue - previous_month_revenue)
        / NULLIF(previous_month_revenue, 0),
        2
    ) AS mom_growth_pct

FROM growth
ORDER BY month;


-- 3. Revenue by product category
SELECT
    c.category_name,

    ROUND(
        SUM(f.net_sales),
        2
    ) AS revenue,

    SUM(f.quantity) AS units_sold,

    COUNT(DISTINCT f.order_id)
        AS orders

FROM warehouse.fact_sales f

JOIN warehouse.dim_product p
    ON p.product_key = f.product_key

JOIN warehouse.dim_category c
    ON c.category_key = p.category_key

WHERE f.order_status = 'completed'

GROUP BY
    c.category_name

ORDER BY revenue DESC;


-- 4. Top 20 products
SELECT
    p.product_name,
    p.sku,
    p.brand,

    ROUND(
        SUM(f.net_sales),
        2
    ) AS revenue,

    SUM(f.quantity) AS units_sold,

    COUNT(DISTINCT f.order_id)
        AS orders

FROM warehouse.fact_sales f

JOIN warehouse.dim_product p
    ON p.product_key = f.product_key

WHERE f.order_status = 'completed'

GROUP BY
    p.product_name,
    p.sku,
    p.brand

ORDER BY revenue DESC

LIMIT 20;


-- 5. Store performance
SELECT
    s.store_name,
    s.city,
    s.state,
    s.region,

    ROUND(
        SUM(f.net_sales),
        2
    ) AS revenue,

    COUNT(DISTINCT f.order_id)
        AS orders,

    ROUND(
        SUM(f.net_sales)
        / NULLIF(
            COUNT(DISTINCT f.order_id),
            0
        ),
        2
    ) AS average_order_value

FROM warehouse.fact_sales f

JOIN warehouse.dim_store s
    ON s.store_key = f.store_key

WHERE
    f.order_status = 'completed'
    AND f.store_key IS NOT NULL

GROUP BY
    s.store_name,
    s.city,
    s.state,
    s.region

ORDER BY revenue DESC;


-- 6. Online vs in-store performance
SELECT
    order_channel,

    COUNT(DISTINCT order_id)
        AS orders,

    SUM(quantity)
        AS units_sold,

    ROUND(
        SUM(net_sales),
        2
    ) AS revenue,

    ROUND(
        SUM(net_sales)
        / NULLIF(
            COUNT(DISTINCT order_id),
            0
        ),
        2
    ) AS average_order_value

FROM warehouse.fact_sales

WHERE order_status = 'completed'

GROUP BY order_channel

ORDER BY revenue DESC;
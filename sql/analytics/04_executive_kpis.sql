-- =========================================================
-- EXECUTIVE KPI ANALYSIS
-- =========================================================


-- 1. Executive sales KPIs

SELECT
    COUNT(DISTINCT order_id) AS total_orders,
    COUNT(DISTINCT customer_key) AS unique_customers,
    SUM(quantity) AS units_sold,
    ROUND(SUM(net_sales), 2) AS total_revenue,

    ROUND(
        SUM(net_sales)
        / NULLIF(COUNT(DISTINCT order_id), 0),
        2
    ) AS average_order_value,

    ROUND(
        SUM(discount_amount),
        2
    ) AS total_discount

FROM warehouse.fact_sales

WHERE order_status = 'completed';


-- =========================================================
-- 2. Revenue by year
-- =========================================================

SELECT
    d.year,

    ROUND(
        SUM(f.net_sales),
        2
    ) AS revenue,

    COUNT(DISTINCT f.order_id)
        AS orders,

    COUNT(DISTINCT f.customer_key)
        AS customers,

    ROUND(
        SUM(f.net_sales)
        / NULLIF(
            COUNT(DISTINCT f.order_id),
            0
        ),
        2
    ) AS average_order_value

FROM warehouse.fact_sales f

JOIN warehouse.dim_date d
    ON d.date_key = f.date_key

WHERE f.order_status = 'completed'

GROUP BY d.year

ORDER BY d.year;


-- =========================================================
-- 3. Revenue concentration
-- =========================================================

WITH product_revenue AS (

    SELECT
        p.product_name,
        SUM(f.net_sales) AS revenue

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_product p
        ON p.product_key = f.product_key

    WHERE f.order_status = 'completed'

    GROUP BY p.product_name
),

ranked AS (

    SELECT
        product_name,
        revenue,

        SUM(revenue) OVER (
            ORDER BY revenue DESC
            ROWS BETWEEN UNBOUNDED PRECEDING
            AND CURRENT ROW
        ) AS cumulative_revenue,

        SUM(revenue) OVER ()
            AS total_revenue

    FROM product_revenue
)

SELECT
    product_name,
    ROUND(revenue, 2) AS revenue,

    ROUND(
        100.0 * revenue / total_revenue,
        2
    ) AS revenue_pct,

    ROUND(
        100.0 * cumulative_revenue
        / total_revenue,
        2
    ) AS cumulative_revenue_pct

FROM ranked

ORDER BY revenue DESC

LIMIT 50;


-- =========================================================
-- 4. Promotion effectiveness
-- =========================================================

SELECT
    p.promotion_name,
    p.promotion_type,

    COUNT(DISTINCT pu.order_id)
        AS orders_using_promotion,

    ROUND(
        SUM(pu.discount_applied),
        2
    ) AS total_discount_given,

    ROUND(
        SUM(f.net_sales),
        2
    ) AS associated_revenue

FROM warehouse.fact_promotion_usage pu

JOIN warehouse.dim_promotion p
    ON p.promotion_key = pu.promotion_key

LEFT JOIN warehouse.fact_sales f
    ON f.order_id = pu.order_id

GROUP BY
    p.promotion_name,
    p.promotion_type

ORDER BY associated_revenue DESC

LIMIT 30;


-- =========================================================
-- 5. Data quality checks
-- =========================================================

SELECT
    'sales_missing_product' AS check_name,
    COUNT(*) AS issue_count

FROM warehouse.fact_sales
WHERE product_key IS NULL

UNION ALL

SELECT
    'sales_missing_customer',
    COUNT(*)
FROM warehouse.fact_sales
WHERE customer_key IS NULL

UNION ALL

SELECT
    'sales_missing_date',
    COUNT(*)
FROM warehouse.fact_sales
WHERE date_key IS NULL

UNION ALL

SELECT
    'negative_inventory',
    COUNT(*)
FROM warehouse.fact_inventory
WHERE quantity_on_hand < 0

UNION ALL

SELECT
    'purchase_quantity_mismatch',
    COUNT(*)
FROM warehouse.fact_purchase_order_item
WHERE quantity_received > quantity_ordered

UNION ALL

SELECT
    'invalid_shipment_dates',
    COUNT(*)
FROM warehouse.fact_shipment
WHERE actual_delivery_date_key IS NOT NULL
AND actual_delivery_date_key
    < shipped_date_key;


-- =========================================================
-- 6. Order/payment reconciliation
-- =========================================================

WITH orders AS (

    SELECT
        order_id,
        SUM(net_sales) AS order_value

    FROM warehouse.fact_sales

    WHERE order_status = 'completed'

    GROUP BY order_id
),

payments AS (

    SELECT
        order_id,
        SUM(amount) AS paid_amount

    FROM warehouse.fact_payment

    WHERE payment_status = 'completed'

    GROUP BY order_id
)

SELECT
    COUNT(*) AS completed_orders,

    COUNT(*) FILTER (
        WHERE COALESCE(
            p.paid_amount,
            0
        ) < o.order_value
    ) AS underpaid_orders,

    ROUND(
        SUM(o.order_value),
        2
    ) AS order_value,

    ROUND(
        SUM(COALESCE(p.paid_amount, 0)),
        2
    ) AS paid_value

FROM orders o

LEFT JOIN payments p
    ON p.order_id = o.order_id;


-- =========================================================
-- 7. Monthly executive trend
-- =========================================================

WITH monthly AS (

    SELECT
        DATE_TRUNC(
            'month',
            d.full_date
        ) AS month,

        SUM(f.net_sales) AS revenue,

        COUNT(DISTINCT f.order_id)
            AS orders,

        COUNT(DISTINCT f.customer_key)
            AS customers

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE f.order_status = 'completed'

    GROUP BY
        DATE_TRUNC(
            'month',
            d.full_date
        )
),

final AS (

    SELECT
        month,
        revenue,
        orders,
        customers,

        LAG(revenue) OVER (
            ORDER BY month
        ) AS previous_revenue,

        LAG(customers) OVER (
            ORDER BY month
        ) AS previous_customers

    FROM monthly
)

SELECT
    month,

    ROUND(revenue, 2)
        AS revenue,

    orders,
    customers,

    ROUND(
        100.0 *
        (revenue - previous_revenue)
        / NULLIF(previous_revenue, 0),
        2
    ) AS revenue_growth_pct,

    ROUND(
        100.0 *
        (customers - previous_customers)
        / NULLIF(previous_customers, 0),
        2
    ) AS customer_growth_pct

FROM final

ORDER BY month;
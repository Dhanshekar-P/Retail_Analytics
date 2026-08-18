-- =========================================================
-- CUSTOMER ANALYTICS
-- RFM + REPEAT PURCHASE + COHORT RETENTION
-- =========================================================


-- 1. Customer RFM
-- Recency  = days since last purchase
-- Frequency = number of orders
-- Monetary  = revenue

WITH customer_metrics AS (

    SELECT
        f.customer_key,

        MAX(d.full_date) AS last_purchase_date,

        COUNT(DISTINCT f.order_id) AS order_count,

        SUM(f.net_sales) AS total_revenue

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE f.order_status = 'completed'

    GROUP BY f.customer_key
),

rfm AS (

    SELECT
        customer_key,

        CURRENT_DATE - last_purchase_date
            AS recency_days,

        order_count AS frequency,

        ROUND(total_revenue, 2)
            AS monetary

    FROM customer_metrics
)

SELECT
    customer_key,
    recency_days,
    frequency,
    monetary,

    NTILE(5) OVER (
        ORDER BY recency_days DESC
    ) AS recency_score,

    NTILE(5) OVER (
        ORDER BY frequency
    ) AS frequency_score,

    NTILE(5) OVER (
        ORDER BY monetary
    ) AS monetary_score

FROM rfm
ORDER BY monetary DESC;


-- =========================================================
-- 2. Customer segments
-- =========================================================

WITH customer_metrics AS (

    SELECT
        customer_key,

        CURRENT_DATE
        - MAX(d.full_date)
            AS recency_days,

        COUNT(DISTINCT order_id)
            AS frequency,

        SUM(net_sales)
            AS monetary

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'

    GROUP BY customer_key
)

SELECT
    customer_key,
    recency_days,
    frequency,
    ROUND(monetary, 2) AS monetary,

    CASE

        WHEN recency_days <= 30
             AND frequency >= 5
             AND monetary >= 10000
            THEN 'Champions'

        WHEN recency_days <= 60
             AND frequency >= 3
            THEN 'Loyal Customers'

        WHEN recency_days <= 90
             AND frequency >= 2
            THEN 'Potential Loyalists'

        WHEN recency_days > 180
             AND frequency >= 2
            THEN 'At Risk'

        WHEN recency_days > 365
            THEN 'Churned'

        ELSE 'Regular'

    END AS customer_segment

FROM customer_metrics

ORDER BY monetary DESC;


-- =========================================================
-- 3. New vs repeat customers by month
-- =========================================================

WITH customer_first_order AS (

    SELECT
        customer_key,
        MIN(d.full_date) AS first_order_date

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'

    GROUP BY customer_key
),

monthly_customer_orders AS (

    SELECT
        f.customer_key,
        DATE_TRUNC(
            'month',
            d.full_date
        ) AS month,

        COUNT(DISTINCT f.order_id)
            AS order_count

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'

    GROUP BY
        f.customer_key,
        DATE_TRUNC(
            'month',
            d.full_date
        )
)

SELECT
    m.month,

    COUNT(*) FILTER (
        WHERE DATE_TRUNC(
            'month',
            c.first_order_date
        ) = m.month
    ) AS new_customers,

    COUNT(*) FILTER (
        WHERE DATE_TRUNC(
            'month',
            c.first_order_date
        ) < m.month
    ) AS returning_customers

FROM monthly_customer_orders m

JOIN customer_first_order c
    ON c.customer_key = m.customer_key

GROUP BY m.month

ORDER BY m.month;


-- =========================================================
-- 4. Monthly repeat purchase rate
-- =========================================================

WITH customer_months AS (

    SELECT
        customer_key,
        DATE_TRUNC(
            'month',
            d.full_date
        ) AS month

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'

    GROUP BY
        customer_key,
        DATE_TRUNC(
            'month',
            d.full_date
        )
),

customer_history AS (

    SELECT
        customer_key,
        month,

        LAG(month) OVER (
            PARTITION BY customer_key
            ORDER BY month
        ) AS previous_purchase_month

    FROM customer_months
)

SELECT
    month,

    COUNT(*) AS active_customers,

    COUNT(*) FILTER (
        WHERE previous_purchase_month
              IS NOT NULL
    ) AS repeat_customers,

    ROUND(
        100.0 *
        COUNT(*) FILTER (
            WHERE previous_purchase_month
                  IS NOT NULL
        )
        / NULLIF(COUNT(*), 0),
        2
    ) AS repeat_customer_rate_pct

FROM customer_history

GROUP BY month

ORDER BY month;


-- =========================================================
-- 5. Customer cohort retention
-- =========================================================

WITH customer_cohort AS (

    SELECT
        customer_key,

        DATE_TRUNC(
            'month',
            MIN(d.full_date)
        ) AS cohort_month

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'

    GROUP BY customer_key
),

customer_activity AS (

    SELECT DISTINCT
        f.customer_key,

        DATE_TRUNC(
            'month',
            d.full_date
        ) AS activity_month

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_date d
        ON d.date_key = f.date_key

    WHERE order_status = 'completed'
),

cohort_activity AS (

    SELECT
        c.cohort_month,
        a.activity_month,

        COUNT(DISTINCT a.customer_key)
            AS active_customers

    FROM customer_cohort c

    JOIN customer_activity a
        ON a.customer_key = c.customer_key

    GROUP BY
        c.cohort_month,
        a.activity_month
),

cohort_size AS (

    SELECT
        cohort_month,
        COUNT(*) AS cohort_customers

    FROM customer_cohort

    GROUP BY cohort_month
)

SELECT
    ca.cohort_month,
    ca.activity_month,

    (
        EXTRACT(
            YEAR FROM AGE(
                ca.activity_month,
                ca.cohort_month
            )
        ) * 12
        +
        EXTRACT(
            MONTH FROM AGE(
                ca.activity_month,
                ca.cohort_month
            )
        )
    )::INTEGER AS months_since_acquisition,

    ca.active_customers,
    cs.cohort_customers,

    ROUND(
        100.0 *
        ca.active_customers
        / NULLIF(cs.cohort_customers, 0),
        2
    ) AS retention_rate_pct

FROM cohort_activity ca

JOIN cohort_size cs
    ON cs.cohort_month = ca.cohort_month

ORDER BY
    ca.cohort_month,
    ca.activity_month;
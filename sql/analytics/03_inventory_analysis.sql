-- =========================================================
-- INVENTORY & SUPPLY CHAIN ANALYTICS
-- =========================================================


-- 1. Current inventory health
SELECT
    w.warehouse_name,
    w.region,

    COUNT(*) AS sku_count,

    SUM(i.quantity_on_hand) AS units_on_hand,

    SUM(i.quantity_reserved) AS units_reserved,

    SUM(
        GREATEST(
            i.quantity_on_hand - i.quantity_reserved,
            0
        )
    ) AS available_units,

    COUNT(*) FILTER (
        WHERE i.quantity_on_hand <= i.reorder_point
    ) AS below_reorder_point,

    ROUND(
        100.0 *
        COUNT(*) FILTER (
            WHERE i.quantity_on_hand <= i.reorder_point
        )
        / NULLIF(COUNT(*), 0),
        2
    ) AS reorder_risk_pct

FROM warehouse.fact_inventory i

JOIN warehouse.dim_warehouse w
    ON w.warehouse_key = i.warehouse_key

GROUP BY
    w.warehouse_name,
    w.region

ORDER BY reorder_risk_pct DESC;


-- =========================================================
-- 2. Products at immediate stockout risk
-- =========================================================

SELECT
    w.warehouse_name,
    p.product_name,
    p.sku,

    i.quantity_on_hand,
    i.quantity_reserved,
    i.reorder_point,

    i.quantity_on_hand
        - i.quantity_reserved
        AS available_stock,

    CASE
        WHEN i.quantity_on_hand <= 0
            THEN 'STOCKOUT'

        WHEN i.quantity_on_hand <= i.reorder_point
            THEN 'REORDER NOW'

        WHEN i.quantity_on_hand
             <= i.reorder_point * 1.5
            THEN 'WATCH'

        ELSE 'HEALTHY'
    END AS inventory_status

FROM warehouse.fact_inventory i

JOIN warehouse.dim_product p
    ON p.product_key = i.product_key

JOIN warehouse.dim_warehouse w
    ON w.warehouse_key = i.warehouse_key

ORDER BY
    CASE
        WHEN i.quantity_on_hand <= 0 THEN 1
        WHEN i.quantity_on_hand <= i.reorder_point THEN 2
        WHEN i.quantity_on_hand <= i.reorder_point * 1.5 THEN 3
        ELSE 4
    END,

    available_stock

LIMIT 100;


-- =========================================================
-- 3. Inventory movement analysis
-- =========================================================

SELECT
    d.year,
    d.month,
    im.movement_type,

    SUM(
        im.quantity_delta
    ) AS net_quantity_change,

    SUM(
        ABS(im.quantity_delta)
    ) AS movement_volume,

    COUNT(*) AS movement_count

FROM warehouse.fact_inventory_movement im

JOIN warehouse.dim_date d
    ON d.date_key = im.date_key

GROUP BY
    d.year,
    d.month,
    im.movement_type

ORDER BY
    d.year,
    d.month,
    im.movement_type;


-- =========================================================
-- 4. Supplier delivery performance
-- =========================================================

SELECT
    s.supplier_name,

    COUNT(*) AS purchase_order_items,

    SUM(p.quantity_ordered)
        AS units_ordered,

    SUM(p.quantity_received)
        AS units_received,

    ROUND(
        100.0 *
        SUM(p.quantity_received)
        / NULLIF(
            SUM(p.quantity_ordered),
            0
        ),
        2
    ) AS fulfillment_rate_pct,

    ROUND(
        AVG(
            CASE
                WHEN p.actual_delivery_date_key IS NOT NULL
                THEN
                    p.actual_delivery_date_key
                    - p.expected_delivery_date_key
            END
        ),
        2
    ) AS avg_delivery_variance_days

FROM warehouse.fact_purchase_order_item p

JOIN warehouse.dim_supplier s
    ON s.supplier_key = p.supplier_key

GROUP BY
    s.supplier_name

ORDER BY
    fulfillment_rate_pct ASC;


-- =========================================================
-- 5. Late purchase orders
-- =========================================================

WITH delivery_metrics AS (

    SELECT
        p.purchase_order_id,
        s.supplier_name,

        TO_DATE(
            p.expected_delivery_date_key::TEXT,
            'YYYYMMDD'
        ) AS expected_date,

        TO_DATE(
            p.actual_delivery_date_key::TEXT,
            'YYYYMMDD'
        ) AS actual_date

    FROM warehouse.fact_purchase_order_item p

    JOIN warehouse.dim_supplier s
        ON s.supplier_key = p.supplier_key

    WHERE
        p.actual_delivery_date_key IS NOT NULL
)

SELECT
    supplier_name,

    COUNT(DISTINCT purchase_order_id)
        AS delivered_orders,

    COUNT(DISTINCT purchase_order_id)
        FILTER (
            WHERE actual_date > expected_date
        ) AS late_orders,

    ROUND(
        100.0 *
        COUNT(DISTINCT purchase_order_id)
        FILTER (
            WHERE actual_date > expected_date
        )
        / NULLIF(
            COUNT(DISTINCT purchase_order_id),
            0
        ),
        2
    ) AS late_delivery_rate_pct

FROM delivery_metrics

GROUP BY supplier_name

ORDER BY late_delivery_rate_pct DESC;


-- =========================================================
-- 6. Return rate by category
-- =========================================================

WITH sold AS (

    SELECT
        p.category_key,
        SUM(f.quantity) AS units_sold

    FROM warehouse.fact_sales f

    JOIN warehouse.dim_product p
        ON p.product_key = f.product_key

    WHERE f.order_status = 'completed'

    GROUP BY p.category_key
),

returned AS (

    SELECT
        p.category_key,
        COUNT(*) AS returned_items,
        SUM(r.refund_amount) AS refund_value

    FROM warehouse.fact_return r

    JOIN warehouse.fact_sales f
        ON f.order_item_id = r.order_item_id

    JOIN warehouse.dim_product p
        ON p.product_key = f.product_key

    GROUP BY p.category_key
)

SELECT
    c.category_name,

    s.units_sold,

    COALESCE(r.returned_items, 0)
        AS returned_items,

    ROUND(
        100.0 *
        COALESCE(r.returned_items, 0)
        / NULLIF(s.units_sold, 0),
        2
    ) AS return_rate_pct,

    ROUND(
        COALESCE(r.refund_value, 0),
        2
    ) AS refund_value

FROM sold s

JOIN warehouse.dim_category c
    ON c.category_key = s.category_key

LEFT JOIN returned r
    ON r.category_key = s.category_key

ORDER BY return_rate_pct DESC;


-- =========================================================
-- 7. Warehouse stock concentration
-- =========================================================

SELECT
    w.warehouse_name,
    w.region,

    SUM(i.quantity_on_hand)
        AS total_stock,

    SUM(
        i.quantity_on_hand
        * p.unit_cost
    ) AS inventory_value,

    COUNT(*) FILTER (
        WHERE i.quantity_on_hand <= 0
    ) AS stockout_skus,

    COUNT(*) FILTER (
        WHERE i.quantity_on_hand <= i.reorder_point
    ) AS reorder_skus

FROM warehouse.fact_inventory i

JOIN warehouse.dim_product p
    ON p.product_key = i.product_key

JOIN warehouse.dim_warehouse w
    ON w.warehouse_key = i.warehouse_key

GROUP BY
    w.warehouse_name,
    w.region

ORDER BY inventory_value DESC;
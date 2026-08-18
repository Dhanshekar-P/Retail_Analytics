-- =========================================================
-- RESET FACT TABLES
-- =========================================================

TRUNCATE
    warehouse.fact_sales,
    warehouse.fact_payment,
    warehouse.fact_shipment,
    warehouse.fact_return,
    warehouse.fact_inventory,
    warehouse.fact_purchase_order_item,
    warehouse.fact_inventory_movement,
    warehouse.fact_promotion_usage
RESTART IDENTITY;


-- =========================================================
-- DIMENSION: PROMOTIONS
-- =========================================================

INSERT INTO warehouse.dim_promotion
(
    promotion_id,
    promotion_name,
    promotion_type,
    discount_value,
    start_date,
    end_date,
    category_id,
    channel,
    minimum_order_value
)
SELECT
    p.promotion_id,
    p.promotion_name,
    p.promotion_type,
    p.discount_value,
    p.start_date,
    p.end_date,
    p.applicable_category_id::INTEGER,
    p.channel,
    p.minimum_order_value
FROM raw.promotions p
ON CONFLICT (promotion_id) DO NOTHING;


-- =========================================================
-- FACT: SALES
-- =========================================================

INSERT INTO warehouse.fact_sales
(
    order_item_id,
    order_id,
    date_key,
    customer_key,
    product_key,
    store_key,
    employee_key,
    quantity,
    unit_price,
    discount_amount,
    gross_sales,
    net_sales,
    order_channel,
    order_status
)
SELECT
    oi.order_item_id,
    o.order_id,
    TO_CHAR(o.order_date, 'YYYYMMDD')::INTEGER,
    c.customer_key,
    p.product_key,
    st.store_key,
    e.employee_key,
    oi.quantity,
    oi.unit_price,
    oi.discount_amount,
    ROUND(oi.quantity * oi.unit_price, 2),
    oi.line_total,
    o.order_channel,
    o.order_status
FROM raw.order_items oi
JOIN raw.orders o
    ON o.order_id = oi.order_id
LEFT JOIN warehouse.dim_customer c
    ON c.customer_id = o.customer_id
LEFT JOIN warehouse.dim_product p
    ON p.product_id = oi.product_id
LEFT JOIN warehouse.dim_store st
    ON st.store_id = o.store_id
LEFT JOIN warehouse.dim_employee e
    ON e.employee_id = o.employee_id
ON CONFLICT (order_item_id) DO NOTHING;


-- =========================================================
-- FACT: PAYMENT
-- =========================================================

INSERT INTO warehouse.fact_payment
(
    payment_id,
    order_id,
    date_key,
    payment_method,
    payment_status,
    amount
)
SELECT
    payment_id,
    order_id,
    TO_CHAR(payment_date, 'YYYYMMDD')::INTEGER,
    payment_method,
    payment_status,
    amount
FROM raw.payments
ON CONFLICT (payment_id) DO NOTHING;


-- =========================================================
-- FACT: SHIPMENT
-- =========================================================

INSERT INTO warehouse.fact_shipment
(
    shipment_id,
    order_id,
    shipped_date_key,
    expected_delivery_date_key,
    actual_delivery_date_key,
    warehouse_key,
    carrier,
    shipment_status
)
SELECT
    s.shipment_id,
    s.order_id,
    TO_CHAR(s.shipped_date, 'YYYYMMDD')::INTEGER,
    TO_CHAR(s.expected_delivery_date, 'YYYYMMDD')::INTEGER,
    CASE
        WHEN s.actual_delivery_date IS NOT NULL
        THEN TO_CHAR(
            s.actual_delivery_date,
            'YYYYMMDD'
        )::INTEGER
    END,
    w.warehouse_key,
    s.carrier,
    s.shipment_status
FROM raw.shipments s
LEFT JOIN warehouse.dim_warehouse w
    ON w.warehouse_id = s.warehouse_id
ON CONFLICT (shipment_id) DO NOTHING;


-- =========================================================
-- FACT: RETURNS
-- =========================================================

INSERT INTO warehouse.fact_return
(
    return_id,
    order_item_id,
    date_key,
    employee_key,
    return_reason,
    return_type,
    refund_amount,
    return_status
)
SELECT
    r.return_id,
    r.order_item_id,
    TO_CHAR(
        r.return_date,
        'YYYYMMDD'
    )::INTEGER,
    e.employee_key,
    r.return_reason,
    r.return_type,
    r.refund_amount,
    r.return_status
FROM raw.returns r
LEFT JOIN warehouse.dim_employee e
    ON e.employee_id =
       r.processed_by_employee_id::INTEGER
ON CONFLICT (return_id) DO NOTHING;


-- =========================================================
-- FACT: INVENTORY
-- =========================================================

INSERT INTO warehouse.fact_inventory
(
    inventory_id,
    warehouse_key,
    product_key,
    date_key,
    quantity_on_hand,
    quantity_reserved,
    reorder_point
)
SELECT
    i.inventory_id,
    w.warehouse_key,
    p.product_key,
    TO_CHAR(
        i.last_counted_date,
        'YYYYMMDD'
    )::INTEGER,
    i.quantity_on_hand,
    i.quantity_reserved,
    i.reorder_point
FROM raw.inventory i
LEFT JOIN warehouse.dim_warehouse w
    ON w.warehouse_id = i.warehouse_id
LEFT JOIN warehouse.dim_product p
    ON p.product_id = i.product_id
ON CONFLICT (inventory_id) DO NOTHING;


-- =========================================================
-- FACT: PURCHASE ORDER ITEMS
-- =========================================================

INSERT INTO warehouse.fact_purchase_order_item
(
    purchase_order_item_id,
    purchase_order_id,
    product_key,
    supplier_key,
    warehouse_key,
    order_date_key,
    expected_delivery_date_key,
    actual_delivery_date_key,
    quantity_ordered,
    quantity_received,
    unit_cost,
    po_status
)
SELECT
    poi.purchase_order_item_id,
    po.purchase_order_id,
    p.product_key,
    s.supplier_key,
    w.warehouse_key,
    TO_CHAR(
        po.order_date,
        'YYYYMMDD'
    )::INTEGER,
    TO_CHAR(
        po.expected_delivery_date,
        'YYYYMMDD'
    )::INTEGER,
    CASE
        WHEN po.actual_delivery_date IS NOT NULL
        THEN TO_CHAR(
            po.actual_delivery_date,
            'YYYYMMDD'
        )::INTEGER
    END,
    poi.quantity_ordered,
    poi.quantity_received,
    poi.unit_cost,
    po.po_status
FROM raw.purchase_order_items poi
JOIN raw.purchase_orders po
    ON po.purchase_order_id =
       poi.purchase_order_id
LEFT JOIN warehouse.dim_product p
    ON p.product_id =
       poi.product_id
LEFT JOIN warehouse.dim_supplier s
    ON s.supplier_id =
       po.supplier_id
LEFT JOIN warehouse.dim_warehouse w
    ON w.warehouse_id =
       po.warehouse_id
ON CONFLICT (purchase_order_item_id) DO NOTHING;


-- =========================================================
-- FACT: INVENTORY MOVEMENTS
-- =========================================================

INSERT INTO warehouse.fact_inventory_movement
(
    movement_id,
    warehouse_key,
    product_key,
    date_key,
    movement_type,
    quantity_delta,
    reference_type,
    reference_id
)
SELECT
    im.movement_id,
    w.warehouse_key,
    p.product_key,
    TO_CHAR(
        im.movement_date,
        'YYYYMMDD'
    )::INTEGER,
    im.movement_type,
    im.quantity_delta,
    im.reference_type,
    im.reference_id::INTEGER
FROM raw.inventory_movements im
LEFT JOIN warehouse.dim_warehouse w
    ON w.warehouse_id =
       im.warehouse_id
LEFT JOIN warehouse.dim_product p
    ON p.product_id =
       im.product_id
ON CONFLICT (movement_id) DO NOTHING;


-- =========================================================
-- FACT: PROMOTION USAGE
-- =========================================================

INSERT INTO warehouse.fact_promotion_usage
(
    promotion_usage_id,
    promotion_key,
    order_id,
    order_item_id,
    discount_applied
)
SELECT
    pu.promotion_usage_id,
    p.promotion_key,
    pu.order_id,
    pu.order_item_id::INTEGER,
    pu.discount_applied
FROM raw.promotion_usage pu
LEFT JOIN warehouse.dim_promotion p
    ON p.promotion_id =
       pu.promotion_id
ON CONFLICT (promotion_usage_id) DO NOTHING;


-- =========================================================
-- SUMMARY
-- =========================================================

SELECT 'fact_sales' AS table_name, COUNT(*) AS row_count
FROM warehouse.fact_sales

UNION ALL
SELECT 'fact_payment', COUNT(*)
FROM warehouse.fact_payment

UNION ALL
SELECT 'fact_shipment', COUNT(*)
FROM warehouse.fact_shipment

UNION ALL
SELECT 'fact_return', COUNT(*)
FROM warehouse.fact_return

UNION ALL
SELECT 'fact_inventory', COUNT(*)
FROM warehouse.fact_inventory

UNION ALL
SELECT 'fact_purchase_order_item', COUNT(*)
FROM warehouse.fact_purchase_order_item

UNION ALL
SELECT 'fact_inventory_movement', COUNT(*)
FROM warehouse.fact_inventory_movement

UNION ALL
SELECT 'fact_promotion_usage', COUNT(*)
FROM warehouse.fact_promotion_usage;
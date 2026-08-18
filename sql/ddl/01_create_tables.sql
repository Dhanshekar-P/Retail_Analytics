CREATE SCHEMA IF NOT EXISTS raw;

DROP TABLE IF EXISTS raw.promotion_usage CASCADE;
DROP TABLE IF EXISTS raw.promotions CASCADE;
DROP TABLE IF EXISTS raw.inventory_movements CASCADE;
DROP TABLE IF EXISTS raw.inventory CASCADE;
DROP TABLE IF EXISTS raw.purchase_order_items CASCADE;
DROP TABLE IF EXISTS raw.purchase_orders CASCADE;
DROP TABLE IF EXISTS raw.returns CASCADE;
DROP TABLE IF EXISTS raw.shipments CASCADE;
DROP TABLE IF EXISTS raw.payments CASCADE;
DROP TABLE IF EXISTS raw.order_items CASCADE;
DROP TABLE IF EXISTS raw.orders CASCADE;
DROP TABLE IF EXISTS raw.customer_loyalty CASCADE;
DROP TABLE IF EXISTS raw.employees CASCADE;
DROP TABLE IF EXISTS raw.customers CASCADE;
DROP TABLE IF EXISTS raw.products CASCADE;
DROP TABLE IF EXISTS raw.suppliers CASCADE;
DROP TABLE IF EXISTS raw.product_categories CASCADE;
DROP TABLE IF EXISTS raw.warehouses CASCADE;
DROP TABLE IF EXISTS raw.stores CASCADE;


CREATE TABLE raw.stores (
    store_id INTEGER,
    store_name TEXT,
    store_code TEXT,
    city TEXT,
    state TEXT,
    region TEXT,
    store_type TEXT,
    opening_date DATE,
    sqft_area NUMERIC,
    is_active BOOLEAN
);

CREATE TABLE raw.warehouses (
    warehouse_id INTEGER,
    warehouse_name TEXT,
    city TEXT,
    state TEXT,
    region TEXT,
    capacity_units INTEGER,
    warehouse_type TEXT,
    is_active BOOLEAN
);

CREATE TABLE raw.product_categories (
    category_id INTEGER,
    category_name TEXT,
    parent_category_id INTEGER
);

CREATE TABLE raw.suppliers (
    supplier_id INTEGER,
    supplier_name TEXT,
    contact_email TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    avg_lead_time_days INTEGER,
    is_active BOOLEAN,
    onboarded_date DATE
);

CREATE TABLE raw.products (
    product_id INTEGER,
    sku TEXT,
    product_name TEXT,
    category_id INTEGER,
    supplier_id INTEGER,
    unit_cost NUMERIC(12,2),
    list_price NUMERIC(12,2),
    brand TEXT,
    launch_date DATE,
    discontinued_date DATE,
    is_active BOOLEAN
);

CREATE TABLE raw.customers (
    customer_id INTEGER,
    full_name TEXT,
    email TEXT,
    phone TEXT,
    city TEXT,
    state TEXT,
    signup_date DATE,
    signup_channel TEXT,
    date_of_birth DATE
);

CREATE TABLE raw.employees (
    employee_id INTEGER,
    full_name TEXT,
    role TEXT,
    store_id INTEGER,
    warehouse_id INTEGER,
    manager_id INTEGER,
    hire_date DATE,
    termination_date DATE,
    is_active BOOLEAN
);

CREATE TABLE raw.customer_loyalty (
    loyalty_id INTEGER,
    customer_id INTEGER,
    enrollment_date DATE,
    tier TEXT,
    points_balance INTEGER,
    points_expired_ytd INTEGER
);

CREATE TABLE raw.orders (
    order_id INTEGER,
    customer_id INTEGER,
    store_id INTEGER,
    employee_id INTEGER,
    order_channel TEXT,
    order_date DATE,
    order_status TEXT,
    order_total NUMERIC(14,2),
    discount_total NUMERIC(14,2)
);

CREATE TABLE raw.order_items (
    order_item_id INTEGER,
    order_id INTEGER,
    product_id INTEGER,
    quantity INTEGER,
    unit_price NUMERIC(12,2),
    discount_amount NUMERIC(12,2),
    line_total NUMERIC(14,2)
);

CREATE TABLE raw.payments (
    payment_id INTEGER,
    order_id INTEGER,
    payment_method TEXT,
    payment_status TEXT,
    amount NUMERIC(14,2),
    payment_date DATE
);

CREATE TABLE raw.shipments (
    shipment_id INTEGER,
    order_id INTEGER,
    warehouse_id INTEGER,
    carrier TEXT,
    shipped_date DATE,
    expected_delivery_date DATE,
    actual_delivery_date DATE,
    shipment_status TEXT
);

CREATE TABLE raw.returns (
    return_id INTEGER,
    order_item_id INTEGER,
    return_date DATE,
    return_reason TEXT,
    return_type TEXT,
    refund_amount NUMERIC(14,2),
    processed_by_employee_id INTEGER,
    return_status TEXT
);

CREATE TABLE raw.inventory (
    inventory_id INTEGER,
    warehouse_id INTEGER,
    product_id INTEGER,
    quantity_on_hand INTEGER,
    quantity_reserved INTEGER,
    reorder_point INTEGER,
    last_counted_date DATE
);

CREATE TABLE raw.purchase_orders (
    purchase_order_id INTEGER,
    supplier_id INTEGER,
    warehouse_id INTEGER,
    order_date DATE,
    expected_delivery_date DATE,
    actual_delivery_date DATE,
    po_status TEXT
);

CREATE TABLE raw.purchase_order_items (
    purchase_order_item_id INTEGER,
    purchase_order_id INTEGER,
    product_id INTEGER,
    quantity_ordered INTEGER,
    quantity_received INTEGER,
    unit_cost NUMERIC(12,2)
);

CREATE TABLE raw.inventory_movements (
    movement_id INTEGER,
    warehouse_id INTEGER,
    product_id INTEGER,
    movement_type TEXT,
    quantity_delta INTEGER,
    reference_type TEXT,
    reference_id INTEGER,
    movement_date DATE
);

CREATE TABLE raw.promotions (
    promotion_id INTEGER,
    promotion_name TEXT,
    promotion_type TEXT,
    discount_value NUMERIC(12,2),
    start_date DATE,
    end_date DATE,
    applicable_category_id INTEGER,
    channel TEXT,
    minimum_order_value NUMERIC(12,2)
);

CREATE TABLE raw.promotion_usage (
    promotion_usage_id INTEGER,
    promotion_id INTEGER,
    order_id INTEGER,
    order_item_id INTEGER,
    discount_applied NUMERIC(14,2)
);
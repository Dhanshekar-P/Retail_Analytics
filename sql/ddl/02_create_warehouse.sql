CREATE SCHEMA IF NOT EXISTS warehouse;

DROP TABLE IF EXISTS warehouse.fact_promotion_usage CASCADE;
DROP TABLE IF EXISTS warehouse.fact_inventory_movement CASCADE;
DROP TABLE IF EXISTS warehouse.fact_purchase_order_item CASCADE;
DROP TABLE IF EXISTS warehouse.fact_inventory CASCADE;
DROP TABLE IF EXISTS warehouse.fact_return CASCADE;
DROP TABLE IF EXISTS warehouse.fact_shipment CASCADE;
DROP TABLE IF EXISTS warehouse.fact_payment CASCADE;
DROP TABLE IF EXISTS warehouse.fact_sales CASCADE;

DROP TABLE IF EXISTS warehouse.dim_promotion CASCADE;
DROP TABLE IF EXISTS warehouse.dim_date CASCADE;
DROP TABLE IF EXISTS warehouse.dim_employee CASCADE;
DROP TABLE IF EXISTS warehouse.dim_customer CASCADE;
DROP TABLE IF EXISTS warehouse.dim_product CASCADE;
DROP TABLE IF EXISTS warehouse.dim_supplier CASCADE;
DROP TABLE IF EXISTS warehouse.dim_warehouse CASCADE;
DROP TABLE IF EXISTS warehouse.dim_store CASCADE;
DROP TABLE IF EXISTS warehouse.dim_category CASCADE;


-- =========================================================
-- DIMENSIONS
-- =========================================================

CREATE TABLE warehouse.dim_date (
    date_key INTEGER PRIMARY KEY,
    full_date DATE UNIQUE NOT NULL,
    year INTEGER,
    quarter INTEGER,
    month INTEGER,
    month_name TEXT,
    week INTEGER,
    day INTEGER,
    day_name TEXT,
    is_weekend BOOLEAN
);


CREATE TABLE warehouse.dim_category (
    category_key SERIAL PRIMARY KEY,
    category_id INTEGER UNIQUE,
    category_name TEXT,
    parent_category_id INTEGER
);


CREATE TABLE warehouse.dim_store (
    store_key SERIAL PRIMARY KEY,
    store_id INTEGER UNIQUE,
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


CREATE TABLE warehouse.dim_warehouse (
    warehouse_key SERIAL PRIMARY KEY,
    warehouse_id INTEGER UNIQUE,
    warehouse_name TEXT,
    city TEXT,
    state TEXT,
    region TEXT,
    capacity_units INTEGER,
    warehouse_type TEXT,
    is_active BOOLEAN
);


CREATE TABLE warehouse.dim_supplier (
    supplier_key SERIAL PRIMARY KEY,
    supplier_id INTEGER UNIQUE,
    supplier_name TEXT,
    city TEXT,
    state TEXT,
    country TEXT,
    avg_lead_time_days INTEGER,
    is_active BOOLEAN,
    onboarded_date DATE
);


CREATE TABLE warehouse.dim_product (
    product_key SERIAL PRIMARY KEY,
    product_id INTEGER UNIQUE,
    sku TEXT,
    product_name TEXT,
    category_key INTEGER,
    supplier_key INTEGER,
    brand TEXT,
    unit_cost NUMERIC(12,2),
    list_price NUMERIC(12,2),
    launch_date DATE,
    discontinued_date DATE,
    is_active BOOLEAN
);


CREATE TABLE warehouse.dim_customer (
    customer_key SERIAL PRIMARY KEY,
    customer_id INTEGER UNIQUE,
    full_name TEXT,
    email TEXT,
    phone TEXT,
    city TEXT,
    state TEXT,
    signup_date DATE,
    signup_channel TEXT,
    date_of_birth DATE
);


CREATE TABLE warehouse.dim_employee (
    employee_key SERIAL PRIMARY KEY,
    employee_id INTEGER UNIQUE,
    full_name TEXT,
    role TEXT,
    store_id INTEGER,
    warehouse_id INTEGER,
    manager_id INTEGER,
    hire_date DATE,
    termination_date DATE,
    is_active BOOLEAN
);


CREATE TABLE warehouse.dim_promotion (
    promotion_key SERIAL PRIMARY KEY,
    promotion_id INTEGER UNIQUE,
    promotion_name TEXT,
    promotion_type TEXT,
    discount_value NUMERIC(12,2),
    start_date DATE,
    end_date DATE,
    category_id INTEGER,
    channel TEXT,
    minimum_order_value NUMERIC(12,2)
);


-- =========================================================
-- FACTS
-- =========================================================

CREATE TABLE warehouse.fact_sales (
    sales_key BIGSERIAL PRIMARY KEY,
    order_item_id INTEGER UNIQUE,
    order_id INTEGER,
    date_key INTEGER,
    customer_key INTEGER,
    product_key INTEGER,
    store_key INTEGER,
    employee_key INTEGER,
    quantity INTEGER,
    unit_price NUMERIC(12,2),
    discount_amount NUMERIC(12,2),
    gross_sales NUMERIC(14,2),
    net_sales NUMERIC(14,2),
    order_channel TEXT,
    order_status TEXT
);


CREATE TABLE warehouse.fact_payment (
    payment_key BIGSERIAL PRIMARY KEY,
    payment_id INTEGER UNIQUE,
    order_id INTEGER,
    date_key INTEGER,
    payment_method TEXT,
    payment_status TEXT,
    amount NUMERIC(14,2)
);


CREATE TABLE warehouse.fact_shipment (
    shipment_key BIGSERIAL PRIMARY KEY,
    shipment_id INTEGER UNIQUE,
    order_id INTEGER,
    shipped_date_key INTEGER,
    expected_delivery_date_key INTEGER,
    actual_delivery_date_key INTEGER,
    warehouse_key INTEGER,
    carrier TEXT,
    shipment_status TEXT
);


CREATE TABLE warehouse.fact_return (
    return_key BIGSERIAL PRIMARY KEY,
    return_id INTEGER UNIQUE,
    order_item_id INTEGER,
    date_key INTEGER,
    employee_key INTEGER,
    return_reason TEXT,
    return_type TEXT,
    refund_amount NUMERIC(14,2),
    return_status TEXT
);


CREATE TABLE warehouse.fact_inventory (
    inventory_key BIGSERIAL PRIMARY KEY,
    inventory_id INTEGER UNIQUE,
    warehouse_key INTEGER,
    product_key INTEGER,
    date_key INTEGER,
    quantity_on_hand INTEGER,
    quantity_reserved INTEGER,
    reorder_point INTEGER
);


CREATE TABLE warehouse.fact_purchase_order_item (
    purchase_item_key BIGSERIAL PRIMARY KEY,
    purchase_order_item_id INTEGER UNIQUE,
    purchase_order_id INTEGER,
    product_key INTEGER,
    supplier_key INTEGER,
    warehouse_key INTEGER,
    order_date_key INTEGER,
    expected_delivery_date_key INTEGER,
    actual_delivery_date_key INTEGER,
    quantity_ordered INTEGER,
    quantity_received INTEGER,
    unit_cost NUMERIC(12,2),
    po_status TEXT
);


CREATE TABLE warehouse.fact_inventory_movement (
    movement_key BIGSERIAL PRIMARY KEY,
    movement_id INTEGER UNIQUE,
    warehouse_key INTEGER,
    product_key INTEGER,
    date_key INTEGER,
    movement_type TEXT,
    quantity_delta INTEGER,
    reference_type TEXT,
    reference_id INTEGER
);


CREATE TABLE warehouse.fact_promotion_usage (
    promotion_usage_key BIGSERIAL PRIMARY KEY,
    promotion_usage_id INTEGER UNIQUE,
    promotion_key INTEGER,
    order_id INTEGER,
    order_item_id INTEGER,
    discount_applied NUMERIC(14,2)
);
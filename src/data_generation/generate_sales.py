from pathlib import Path
import random
import numpy as np
import pandas as pd

SEED = 42
random.seed(SEED)
np.random.seed(SEED)

OUTPUT_DIR = Path("data/raw")

ORDER_COUNT = 500_000
AVG_ITEMS_PER_ORDER = 3


def load_data():
    customers = pd.read_csv(OUTPUT_DIR / "customers.csv")
    stores = pd.read_csv(OUTPUT_DIR / "stores.csv")
    employees = pd.read_csv(OUTPUT_DIR / "employees.csv")
    products = pd.read_csv(OUTPUT_DIR / "products.csv")

    return customers, stores, employees, products


def generate_orders(customers, stores, employees):
    print("Generating orders...")

    customer_ids = customers["customer_id"].to_numpy()
    store_ids = stores["store_id"].to_numpy()
    employee_ids = employees["employee_id"].to_numpy()

    order_dates = pd.to_datetime(
        np.random.choice(
            pd.date_range("2023-01-01", "2025-12-31"),
            size=ORDER_COUNT
        )
    )

    channels = np.random.choice(
        ["online", "in-store"],
        size=ORDER_COUNT,
        p=[0.42, 0.58]
    )

    statuses = np.random.choice(
        ["completed", "cancelled", "pending", "returned"],
        size=ORDER_COUNT,
        p=[0.90, 0.04, 0.02, 0.04]
    )

    rows = []

    for i in range(ORDER_COUNT):

        channel = channels[i]

        if channel == "in-store":
            store_id = random.choice(store_ids)
            employee_id = random.choice(employee_ids)
        else:
            store_id = None
            employee_id = None

        rows.append({
            "order_id": i + 1,
            "customer_id": random.choice(customer_ids),
            "store_id": store_id,
            "employee_id": employee_id,
            "order_channel": channel,
            "order_date": order_dates[i].date(),
            "order_status": statuses[i],
        })

    return pd.DataFrame(rows)


def generate_order_items(orders, products):
    print("Generating order items...")

    product_ids = products["product_id"].to_numpy()

    rows = []
    item_id = 1

    for _, order in orders.iterrows():

        item_count = random.choices(
            [1, 2, 3, 4, 5, 6],
            weights=[0.30, 0.30, 0.20, 0.12, 0.06, 0.02]
        )[0]

        selected_products = np.random.choice(
            product_ids,
            size=item_count,
            replace=False
        )

        for product_id in selected_products:

            product = products[
                products["product_id"] == product_id
            ].iloc[0]

            quantity = random.choices(
                [1, 2, 3, 4, 5],
                weights=[0.60, 0.22, 0.10, 0.06, 0.02]
            )[0]

            unit_price = round(
                float(product["list_price"])
                * random.uniform(0.90, 1.10),
                2
            )

            discount_amount = round(
                unit_price
                * quantity
                * random.uniform(0, 0.20),
                2
            )

            line_total = round(
                (unit_price * quantity)
                - discount_amount,
                2
            )

            rows.append({
                "order_item_id": item_id,
                "order_id": order["order_id"],
                "product_id": int(product_id),
                "quantity": quantity,
                "unit_price": unit_price,
                "discount_amount": discount_amount,
                "line_total": line_total,
            })

            item_id += 1

    df = pd.DataFrame(rows)

    # Intentional source-system anomalies
    anomaly_count = int(len(df) * 0.001)

    anomaly_indexes = np.random.choice(
        df.index,
        size=anomaly_count,
        replace=False
    )

    df.loc[
        anomaly_indexes[:len(anomaly_indexes) // 2],
        "quantity"
    ] = 0

    df.loc[
        anomaly_indexes[len(anomaly_indexes) // 2:],
        "quantity"
    ] = -1

    return df


def update_order_totals(orders, order_items):

    totals = (
        order_items
        .groupby("order_id")
        .agg(
            order_total=("line_total", "sum"),
            discount_total=("discount_amount", "sum")
        )
        .reset_index()
    )

    orders = orders.merge(
        totals,
        on="order_id",
        how="left"
    )

    orders["order_total"] = orders["order_total"].round(2)
    orders["discount_total"] = orders["discount_total"].round(2)

    return orders


def save(df, filename):

    path = OUTPUT_DIR / filename

    df.to_csv(
        path,
        index=False
    )

    print(
        f"{filename:<25} {len(df):>10,} rows"
    )


def main():

    OUTPUT_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    customers, stores, employees, products = load_data()

    orders = generate_orders(
        customers,
        stores,
        employees
    )

    order_items = generate_order_items(
        orders,
        products
    )

    orders = update_order_totals(
        orders,
        order_items
    )

    save(orders, "orders.csv")
    save(order_items, "order_items.csv")

    print("\nSales transaction generation complete.")


if __name__ == "__main__":
    main()
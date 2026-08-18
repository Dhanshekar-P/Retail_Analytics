from pathlib import Path
import random
import numpy as np
import pandas as pd

SEED = 42
random.seed(SEED)
np.random.seed(SEED)

OUTPUT_DIR = Path("data/raw")


def load_data():
    orders = pd.read_csv(
        OUTPUT_DIR / "orders.csv",
        parse_dates=["order_date"]
    )

    order_items = pd.read_csv(
        OUTPUT_DIR / "order_items.csv"
    )

    employees = pd.read_csv(
        OUTPUT_DIR / "employees.csv"
    )

    warehouses = pd.read_csv(
        OUTPUT_DIR / "warehouses.csv"
    )

    return orders, order_items, employees, warehouses


# ---------------------------------------------------------
# PAYMENTS
# ---------------------------------------------------------

def generate_payments(orders):

    print("Generating payments...")

    rows = []
    payment_id = 1

    methods = [
        "card",
        "UPI",
        "wallet",
        "COD",
        "net-banking"
    ]

    for _, order in orders.iterrows():

        # Most orders have one payment.
        payment_count = 2 if random.random() < 0.06 else 1

        remaining_amount = float(order["order_total"])

        for payment_number in range(payment_count):

            if payment_number == payment_count - 1:
                amount = remaining_amount
            else:
                amount = round(
                    remaining_amount * random.uniform(0.3, 0.7),
                    2
                )

            remaining_amount -= amount

            status = random.choices(
                ["success", "failed", "refunded"],
                weights=[0.91, 0.06, 0.03]
            )[0]

            payment_date = order["order_date"]

            # COD payment can happen after the order.
            if methods[payment_id % len(methods)] == "COD":
                payment_date += pd.Timedelta(
                    days=random.randint(0, 7)
                )

            rows.append({
                "payment_id": payment_id,
                "order_id": int(order["order_id"]),
                "payment_method": random.choice(methods),
                "payment_status": status,
                "amount": round(max(amount, 0), 2),
                "payment_date": payment_date.date()
            })

            payment_id += 1

    df = pd.DataFrame(rows)

    # Duplicate webhook/payment records.
    duplicate_count = int(len(df) * 0.002)

    duplicates = df.sample(
        duplicate_count,
        random_state=SEED
    ).copy()

    duplicates["payment_id"] = range(
        df["payment_id"].max() + 1,
        df["payment_id"].max() + 1 + len(duplicates)
    )

    df = pd.concat(
        [df, duplicates],
        ignore_index=True
    )

    return df


# ---------------------------------------------------------
# SHIPMENTS
# ---------------------------------------------------------

def generate_shipments(orders, warehouses):

    print("Generating shipments...")

    delivery_orders = orders[
        orders["order_channel"].str.lower() == "online"
    ].copy()

    rows = []

    carriers = [
        "Delhivery",
        "BlueDart",
        "Ecom Express",
        "XpressBees",
        "DTDC"
    ]

    for shipment_id, (_, order) in enumerate(
        delivery_orders.iterrows(),
        start=1
    ):

        shipped_date = (
            order["order_date"]
            + pd.Timedelta(days=random.randint(0, 3))
        )

        expected_date = (
            shipped_date
            + pd.Timedelta(days=random.randint(2, 7))
        )

        status = random.choices(
            [
                "delivered",
                "in-transit",
                "delayed",
                "lost"
            ],
            weights=[0.87, 0.07, 0.05, 0.01]
        )[0]

        if status in ["in-transit", "lost"]:

            actual_date = None

        else:

            actual_date = (
                expected_date
                + pd.Timedelta(
                    days=random.randint(-1, 4)
                )
            )

        rows.append({
            "shipment_id": shipment_id,
            "order_id": int(order["order_id"]),
            "warehouse_id": random.choice(
                warehouses["warehouse_id"].tolist()
            ),
            "carrier": random.choice(carriers),
            "shipped_date": shipped_date.date(),
            "expected_delivery_date": expected_date.date(),
            "actual_delivery_date": (
                actual_date.date()
                if actual_date is not None
                else None
            ),
            "shipment_status": status
        })

    return pd.DataFrame(rows)


# ---------------------------------------------------------
# RETURNS
# ---------------------------------------------------------

def generate_returns(
    orders,
    order_items,
    employees
):

    print("Generating returns...")

    # Only a subset of completed/returned orders
    # generate return records.
    eligible_orders = orders[
        orders["order_status"].isin(
            ["completed", "returned"]
        )
    ]

    eligible_items = order_items[
        order_items["order_id"].isin(
            eligible_orders["order_id"]
        )
    ]

    return_count = min(
        50_000,
        int(len(eligible_items) * 0.04)
    )

    selected_items = eligible_items.sample(
        return_count,
        random_state=SEED
    )

    reasons = [
        "damaged",
        "wrong item",
        "quality issue",
        "changed mind",
        "late delivery",
        "size issue"
    ]

    rows = []

    for return_id, (_, item) in enumerate(
        selected_items.iterrows(),
        start=1
    ):

        order = orders[
            orders["order_id"] == item["order_id"]
        ].iloc[0]

        order_date = order["order_date"]

        # Usually after order date, but intentionally
        # introduce a small number of bad records.
        if random.random() < 0.01:
            return_date = (
                order_date
                - pd.Timedelta(
                    days=random.randint(1, 5)
                )
            )
        else:
            return_date = (
                order_date
                + pd.Timedelta(
                    days=random.randint(1, 45)
                )
            )

        return_type = random.choice(
            ["full", "partial"]
        )

        original_value = abs(
            float(item["line_total"])
        )

        if return_type == "full":
            refund = original_value
        else:
            refund = original_value * random.uniform(
                0.3,
                0.8
            )

        # Restocking/processing fees create differences
        # between line total and refund amount.
        refund *= random.uniform(0.90, 1.00)

        rows.append({
            "return_id": return_id,
            "order_item_id": int(
                item["order_item_id"]
            ),
            "return_date": return_date.date(),
            "return_reason": random.choice(reasons),
            "return_type": return_type,
            "refund_amount": round(
                refund,
                2
            ),
            "processed_by_employee_id": (
                random.choice(
                    employees["employee_id"].tolist()
                )
                if random.random() > 0.15
                else None
            ),
            "return_status": random.choices(
                [
                    "approved",
                    "rejected",
                    "pending"
                ],
                weights=[0.78, 0.12, 0.10]
            )[0]
        })

    return pd.DataFrame(rows)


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

    orders, order_items, employees, warehouses = (
        load_data()
    )

    payments = generate_payments(
        orders
    )

    shipments = generate_shipments(
        orders,
        warehouses
    )

    returns = generate_returns(
        orders,
        order_items,
        employees
    )

    save(
        payments,
        "payments.csv"
    )

    save(
        shipments,
        "shipments.csv"
    )

    save(
        returns,
        "returns.csv"
    )

    print(
        "\nFulfillment data generation complete."
    )


if __name__ == "__main__":
    main()
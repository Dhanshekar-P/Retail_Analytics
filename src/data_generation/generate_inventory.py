from pathlib import Path
import random
import numpy as np
import pandas as pd

SEED = 42
random.seed(SEED)
np.random.seed(SEED)

OUTPUT_DIR = Path("data/raw")

PURCHASE_ORDER_COUNT = 40_000
PURCHASE_ORDER_ITEM_COUNT = 130_000
INVENTORY_MOVEMENT_COUNT = 900_000


def load_data():
    warehouses = pd.read_csv(
        OUTPUT_DIR / "warehouses.csv"
    )

    suppliers = pd.read_csv(
        OUTPUT_DIR / "suppliers.csv"
    )

    products = pd.read_csv(
        OUTPUT_DIR / "products.csv"
    )

    orders = pd.read_csv(
        OUTPUT_DIR / "orders.csv"
    )

    returns = pd.read_csv(
        OUTPUT_DIR / "returns.csv"
    )

    return (
        warehouses,
        suppliers,
        products,
        orders,
        returns
    )


# ---------------------------------------------------------
# INVENTORY
# ---------------------------------------------------------

def generate_inventory(
    warehouses,
    products
):

    print("Generating inventory...")

    # Not every warehouse carries every product.
    # Each warehouse receives a random assortment.

    rows = []

    inventory_id = 1

    for warehouse_id in warehouses["warehouse_id"]:

        product_sample = products.sample(
            n=min(
                1000,
                len(products)
            ),
            random_state=SEED + int(warehouse_id)
        )

        for _, product in product_sample.iterrows():

            quantity = max(
                0,
                int(np.random.normal(150, 100))
            )

            reserved = min(
                quantity,
                int(np.random.exponential(15))
            )

            reorder_point = max(
                10,
                int(quantity * random.uniform(0.20, 0.50))
            )

            rows.append({
                "inventory_id": inventory_id,
                "warehouse_id": int(warehouse_id),
                "product_id": int(product["product_id"]),
                "quantity_on_hand": quantity,
                "quantity_reserved": reserved,
                "reorder_point": reorder_point,
                "last_counted_date": (
                    pd.Timestamp("2025-12-01")
                    + pd.Timedelta(
                        days=random.randint(0, 30)
                    )
                ).date()
            })

            inventory_id += 1

    df = pd.DataFrame(rows)

    # Intentional inventory discrepancies.
    anomaly_count = max(
        1,
        int(len(df) * 0.01)
    )

    anomaly_indexes = np.random.choice(
        df.index,
        size=anomaly_count,
        replace=False
    )

    df.loc[
        anomaly_indexes,
        "quantity_on_hand"
    ] = -1

    return df


# ---------------------------------------------------------
# PURCHASE ORDERS
# ---------------------------------------------------------

def generate_purchase_orders(
    suppliers,
    warehouses
):

    print("Generating purchase orders...")

    rows = []

    for purchase_order_id in range(
        1,
        PURCHASE_ORDER_COUNT + 1
    ):

        order_date = (
            pd.Timestamp("2023-01-01")
            + pd.Timedelta(
                days=random.randint(
                    0,
                    1095
                )
            )
        )

        expected_date = (
            order_date
            + pd.Timedelta(
                days=random.randint(5, 30)
            )
        )

        status = random.choices(
            [
                "received",
                "open",
                "delayed",
                "cancelled"
            ],
            weights=[
                0.65,
                0.20,
                0.10,
                0.05
            ]
        )[0]

        if status in ["received", "delayed"]:

            actual_date = (
                expected_date
                + pd.Timedelta(
                    days=random.randint(
                        -2,
                        15
                    )
                )
            )

        else:

            actual_date = None

        rows.append({
            "purchase_order_id": purchase_order_id,
            "supplier_id": int(
                random.choice(
                    suppliers["supplier_id"]
                )
            ),
            "warehouse_id": int(
                random.choice(
                    warehouses["warehouse_id"]
                )
            ),
            "order_date": order_date.date(),
            "expected_delivery_date": (
                expected_date.date()
            ),
            "actual_delivery_date": (
                actual_date.date()
                if actual_date is not None
                else None
            ),
            "po_status": status
        })

    return pd.DataFrame(rows)


# ---------------------------------------------------------
# PURCHASE ORDER ITEMS
# ---------------------------------------------------------

def generate_purchase_order_items(
    purchase_orders,
    products
):

    print("Generating purchase order items...")

    rows = []

    for item_id in range(
        1,
        PURCHASE_ORDER_ITEM_COUNT + 1
    ):

        purchase_order = purchase_orders.iloc[
            (item_id - 1)
            % len(purchase_orders)
        ]

        product = products.iloc[
            random.randrange(
                len(products)
            )
        ]

        quantity_ordered = random.randint(
            10,
            500
        )

        # Some purchase orders have shortages.
        if random.random() < 0.15:

            quantity_received = random.randint(
                0,
                quantity_ordered - 1
            )

        else:

            quantity_received = quantity_ordered

        unit_cost = product["unit_cost"]

        if pd.isna(unit_cost):
            unit_cost = (
                product["list_price"]
                * random.uniform(
                    0.40,
                    0.70
                )
            )

        rows.append({
            "purchase_order_item_id": item_id,
            "purchase_order_id": int(
                purchase_order["purchase_order_id"]
            ),
            "product_id": int(
                product["product_id"]
            ),
            "quantity_ordered": quantity_ordered,
            "quantity_received": quantity_received,
            "unit_cost": round(
                float(unit_cost),
                2
            )
        })

    return pd.DataFrame(rows)


# ---------------------------------------------------------
# INVENTORY MOVEMENTS
# ---------------------------------------------------------

def generate_inventory_movements(
    warehouses,
    products,
    orders,
    purchase_orders,
    returns
):

    print("Generating inventory movements...")

    movement_types = [
        "sale",
        "return",
        "receipt",
        "adjustment",
        "damage",
        "transfer"
    ]

    weights = [
        0.52,
        0.08,
        0.20,
        0.08,
        0.05,
        0.07
    ]

    rows = []

    for movement_id in range(
        1,
        INVENTORY_MOVEMENT_COUNT + 1
    ):

        movement_type = random.choices(
            movement_types,
            weights=weights
        )[0]

        quantity = random.randint(
            1,
            50
        )

        # Inventory increases/decreases.
        if movement_type in [
            "sale",
            "damage"
        ]:
            quantity *= -1

        reference_type = None
        reference_id = None

        if movement_type == "sale":

            reference_type = "order"

            reference_id = int(
                random.choice(
                    orders["order_id"]
                )
            )

        elif movement_type == "return":

            reference_type = "return"

            reference_id = int(
                random.choice(
                    returns["return_id"]
                )
            )

        elif movement_type == "receipt":

            reference_type = "purchase_order"

            reference_id = int(
                random.choice(
                    purchase_orders[
                        "purchase_order_id"
                    ]
                )
            )

        elif movement_type == "transfer":

            reference_type = "transfer"

            reference_id = (
                random.randint(
                    1,
                    100_000
                )
            )

        else:

            reference_type = movement_type

        movement_date = (
            pd.Timestamp("2023-01-01")
            + pd.Timedelta(
                days=random.randint(
                    0,
                    1095
                )
            )
        )

        rows.append({
            "movement_id": movement_id,
            "warehouse_id": int(
                random.choice(
                    warehouses["warehouse_id"]
                )
            ),
            "product_id": int(
                random.choice(
                    products["product_id"]
                )
            ),
            "movement_type": movement_type,
            "quantity_delta": quantity,
            "reference_type": reference_type,
            "reference_id": reference_id,
            "movement_date": movement_date.date()
        })

    return pd.DataFrame(rows)


def save(df, filename):

    path = OUTPUT_DIR / filename

    df.to_csv(
        path,
        index=False
    )

    print(
        f"{filename:<30} {len(df):>10,} rows"
    )


def main():

    OUTPUT_DIR.mkdir(
        parents=True,
        exist_ok=True
    )

    (
        warehouses,
        suppliers,
        products,
        orders,
        returns
    ) = load_data()

    inventory = generate_inventory(
        warehouses,
        products
    )

    purchase_orders = generate_purchase_orders(
        suppliers,
        warehouses
    )

    purchase_order_items = (
        generate_purchase_order_items(
            purchase_orders,
            products
        )
    )

    inventory_movements = (
        generate_inventory_movements(
            warehouses,
            products,
            orders,
            purchase_orders,
            returns
        )
    )

    save(
        inventory,
        "inventory.csv"
    )

    save(
        purchase_orders,
        "purchase_orders.csv"
    )

    save(
        purchase_order_items,
        "purchase_order_items.csv"
    )

    save(
        inventory_movements,
        "inventory_movements.csv"
    )

    print(
        "\nInventory and procurement generation complete."
    )


if __name__ == "__main__":
    main()
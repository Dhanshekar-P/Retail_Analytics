from pathlib import Path
import subprocess

DB_CONTAINER = "retail-analytics-postgres"
DB_NAME = "retail_analytics"
DB_USER = "postgres"

RAW_DIR = Path("data/raw")

TABLES = [
    ("stores.csv", "stores"),
    ("warehouses.csv", "warehouses"),
    ("product_categories.csv", "product_categories"),
    ("suppliers.csv", "suppliers"),
    ("products.csv", "products"),
    ("customers.csv", "customers"),
    ("employees.csv", "employees"),
    ("customer_loyalty.csv", "customer_loyalty"),
    ("orders.csv", "orders"),
    ("order_items.csv", "order_items"),
    ("payments.csv", "payments"),
    ("shipments.csv", "shipments"),
    ("returns.csv", "returns"),
    ("inventory.csv", "inventory"),
    ("purchase_orders.csv", "purchase_orders"),
    ("purchase_order_items.csv", "purchase_order_items"),
    ("inventory_movements.csv", "inventory_movements"),
    ("promotions.csv", "promotions"),
    ("promotion_usage.csv", "promotion_usage"),
]


def load_table(csv_file, table_name):

    csv_path = RAW_DIR / csv_file

    print(f"Loading {table_name}...")

    command = [
        "docker",
        "exec",
        "-i",
        DB_CONTAINER,
        "psql",
        "-U",
        DB_USER,
        "-d",
        DB_NAME,
        "-c",
        f"""
        COPY raw.{table_name}
        FROM STDIN
        WITH (
            FORMAT CSV,
            HEADER TRUE,
            NULL ''
        );
        """
    ]

    with open(csv_path, "rb") as file:

        result = subprocess.run(
            command,
            stdin=file,
            capture_output=True,
            text=True
        )

    if result.returncode != 0:
        print(result.stderr)
        raise RuntimeError(
            f"Failed to load {table_name}"
        )

    print(f"Loaded {table_name}")


def main():

    for csv_file, table_name in TABLES:
        load_table(csv_file, table_name)

    print("\nAll raw datasets loaded successfully.")


if __name__ == "__main__":
    main()
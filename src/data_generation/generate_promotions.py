from pathlib import Path
import random
import numpy as np
import pandas as pd

SEED = 42
random.seed(SEED)
np.random.seed(SEED)

OUTPUT_DIR = Path("data/raw")

PROMOTION_COUNT = 400
PROMOTION_USAGE_COUNT = 300_000


def load_data():
    categories = pd.read_csv(
        OUTPUT_DIR / "product_categories.csv"
    )

    products = pd.read_csv(
        OUTPUT_DIR / "products.csv"
    )

    orders = pd.read_csv(
        OUTPUT_DIR / "orders.csv"
    )

    order_items = pd.read_csv(
        OUTPUT_DIR / "order_items.csv"
    )

    return (
        categories,
        products,
        orders,
        order_items
    )


def generate_promotions(categories):

    print("Generating promotions...")

    rows = []

    promotion_types = [
        "percentage_discount",
        "flat_discount",
        "buy_one_get_one",
        "bundle"
    ]

    channels = [
        "online",
        "in-store",
        "both"
    ]

    for promotion_id in range(
        1,
        PROMOTION_COUNT + 1
    ):

        start_date = (
            pd.Timestamp("2023-01-01")
            + pd.Timedelta(
                days=random.randint(
                    0,
                    1060
                )
            )
        )

        duration = random.randint(
            3,
            45
        )

        end_date = (
            start_date
            + pd.Timedelta(
                days=duration
            )
        )

        promotion_type = random.choice(
            promotion_types
        )

        if promotion_type == "percentage_discount":
            discount_value = random.choice(
                [5, 10, 15, 20, 25, 30, 40, 50]
            )

        elif promotion_type == "flat_discount":
            discount_value = random.choice(
                [100, 200, 300, 500, 750, 1000]
            )

        else:
            discount_value = random.choice(
                [10, 15, 20, 25]
            )

        rows.append({
            "promotion_id": promotion_id,
            "promotion_name": (
                f"{promotion_type.replace('_', ' ').title()} "
                f"Campaign {promotion_id:04d}"
            ),
            "promotion_type": promotion_type,
            "discount_value": discount_value,
            "start_date": start_date.date(),
            "end_date": end_date.date(),
            "applicable_category_id": (
                int(
                    random.choice(
                        categories["category_id"]
                    )
                )
                if random.random() < 0.80
                else None
            ),
            "channel": random.choice(channels),
            "minimum_order_value": random.choice(
                [None, 500, 1000, 1500, 2500]
            ),
        })

    return pd.DataFrame(rows)


def generate_promotion_usage(
    promotions,
    orders,
    order_items
):

    print("Generating promotion usage...")

    rows = []

    promotion_ids = (
        promotions["promotion_id"]
        .to_numpy()
    )

    order_ids = (
        orders["order_id"]
        .to_numpy()
    )

    item_ids = (
        order_items["order_item_id"]
        .to_numpy()
    )

    for usage_id in range(
        1,
        PROMOTION_USAGE_COUNT + 1
    ):

        promotion_id = int(
            random.choice(
                promotion_ids
            )
        )

        order_id = int(
            random.choice(
                order_ids
            )
        )

        order_item_id = (
            int(
                random.choice(
                    item_ids
                )
            )
            if random.random() < 0.75
            else None
        )

        rows.append({
            "promotion_usage_id": usage_id,
            "promotion_id": promotion_id,
            "order_id": order_id,
            "order_item_id": order_item_id,
            "discount_applied": round(
                random.uniform(
                    20,
                    1500
                ),
                2
            )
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
        categories,
        products,
        orders,
        order_items
    ) = load_data()

    promotions = generate_promotions(
        categories
    )

    promotion_usage = (
        generate_promotion_usage(
            promotions,
            orders,
            order_items
        )
    )

    save(
        promotions,
        "promotions.csv"
    )

    save(
        promotion_usage,
        "promotion_usage.csv"
    )

    print(
        "\nPromotion generation complete."
    )


if __name__ == "__main__":
    main()
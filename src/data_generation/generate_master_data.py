from pathlib import Path
import random
import numpy as np
import pandas as pd
from faker import Faker

fake = Faker("en_IN")

SEED = 42
random.seed(SEED)
np.random.seed(SEED)

OUTPUT_DIR = Path("data/raw")
OUTPUT_DIR.mkdir(parents=True, exist_ok=True)


STATES = {
    "Maharashtra": ["Mumbai", "Pune", "Nagpur", "Nashik"],
    "Karnataka": ["Bengaluru", "Mysuru", "Mangalore"],
    "Tamil Nadu": ["Chennai", "Coimbatore"],
    "Telangana": ["Hyderabad"],
    "Gujarat": ["Ahmedabad", "Surat"],
    "Delhi": ["New Delhi"],
    "West Bengal": ["Kolkata"],
    "Rajasthan": ["Jaipur"],
    "Uttar Pradesh": ["Lucknow", "Noida"],
    "Kerala": ["Kochi", "Thiruvananthapuram"],
}

REGIONS = {
    "Maharashtra": "West",
    "Gujarat": "West",
    "Rajasthan": "North",
    "Delhi": "North",
    "Uttar Pradesh": "North",
    "Karnataka": "South",
    "Tamil Nadu": "South",
    "Telangana": "South",
    "Kerala": "South",
    "West Bengal": "East",
}


def generate_stores(n=180):
    rows = []

    for store_id in range(1, n + 1):
        state = random.choice(list(STATES))
        city = random.choice(STATES[state])

        rows.append({
            "store_id": store_id,
            "store_name": f"{city} Store {store_id:03d}",
            "store_code": f"STR-{store_id:04d}",
            "city": city,
            "state": state,
            "region": REGIONS[state],
            "store_type": random.choices(
                ["flagship", "standard", "express"],
                weights=[0.10, 0.70, 0.20]
            )[0],
            "opening_date": fake.date_between(
                start_date="-8y",
                end_date="-30d"
            ),
            "sqft_area": random.randint(1500, 25000),
            "is_active": random.random() > 0.07,
        })

    df = pd.DataFrame(rows)

    # Intentional data-quality problems
    missing = np.random.choice(
        df.index,
        size=int(len(df) * 0.03),
        replace=False
    )
    df.loc[missing, "sqft_area"] = np.nan

    inconsistent = np.random.choice(
        df.index,
        size=int(len(df) * 0.03),
        replace=False
    )

    df.loc[inconsistent, "store_name"] = (
        df.loc[inconsistent, "store_name"]
        .str.replace(" Store ", " - ", regex=False)
    )

    return df


def generate_warehouses(n=25):
    rows = []

    for warehouse_id in range(1, n + 1):
        state = random.choice(list(STATES))
        city = random.choice(STATES[state])

        rows.append({
            "warehouse_id": warehouse_id,
            "warehouse_name": f"{city} Warehouse {warehouse_id:02d}",
            "city": city,
            "state": state,
            "region": REGIONS[state],
            "capacity_units": random.randint(50_000, 500_000),
            "warehouse_type": random.choice(
                ["regional", "dark-store"]
            ),
            "is_active": random.random() > 0.08,
        })

    return pd.DataFrame(rows)


def generate_categories():
    hierarchy = {
        "Electronics": [
            "Mobile Accessories",
            "Laptops",
            "Audio",
        ],
        "Home & Kitchen": [
            "Appliances",
            "Cookware",
            "Furniture",
        ],
        "Grocery": [
            "Staples",
            "Snacks",
            "Beverages",
        ],
        "Fashion": [
            "Men Fashion",
            "Women Fashion",
            "Footwear",
        ],
        "Beauty": [
            "Skincare",
            "Haircare",
            "Makeup",
        ],
        "Sports": [
            "Fitness",
            "Outdoor",
        ],
        "Books": [
            "Fiction",
            "Non Fiction",
            "Educational",
        ],
        "Toys": [
            "Action Toys",
            "Board Games",
            "Baby Products",
        ],
    }

    rows = []
    category_id = 1

    for parent, children in hierarchy.items():

        parent_id = category_id

        rows.append({
            "category_id": parent_id,
            "category_name": parent,
            "parent_category_id": None,
        })

        category_id += 1

        for child in children:

            rows.append({
                "category_id": category_id,
                "category_name": child,
                "parent_category_id": parent_id,
            })

            category_id += 1

    return pd.DataFrame(rows)


def generate_suppliers(n=250):
    rows = []

    for supplier_id in range(1, n + 1):

        state = random.choice(list(STATES))
        city = random.choice(STATES[state])

        rows.append({
            "supplier_id": supplier_id,
            "supplier_name": fake.company(),
            "contact_email": fake.email(),
            "city": city,
            "state": state,
            "country": "India",
            "avg_lead_time_days": max(
                2,
                int(np.random.normal(14, 5))
            ),
            "is_active": random.random() > 0.08,
            "onboarded_date": fake.date_between(
                start_date="-8y",
                end_date="-30d"
            ),
        })

    df = pd.DataFrame(rows)

    # Missing supplier contact information
    for column in ["contact_email", "city"]:
        indexes = np.random.choice(
            df.index,
            size=int(len(df) * 0.04),
            replace=False
        )
        df.loc[indexes, column] = None

    return df


def generate_products(n=6000, categories=None, suppliers=None):
    brands = [
        "Nova",
        "Vertex",
        "Aster",
        "Nexa",
        "Orion",
        "Prime",
        "Zenith",
    ]

    rows = []

    for product_id in range(1, n + 1):

        unit_cost = round(
            np.random.lognormal(
                mean=np.log(500),
                sigma=0.7
            ),
            2
        )

        list_price = round(
            unit_cost * random.uniform(1.15, 2.5),
            2
        )

        launch_date = fake.date_between(
            start_date="-6y",
            end_date="-60d"
        )

        discontinued = None

        if random.random() < 0.06:
            discontinued = fake.date_between(
                start_date=launch_date,
                end_date="-30d"
            )

        rows.append({
            "product_id": product_id,
            "sku": f"SKU-{product_id:07d}",
            "product_name": f"{random.choice(brands)} {fake.word().title()}",
            "category_id": random.choice(
                categories["category_id"].tolist()
            ),
            "supplier_id": random.choice(
                suppliers["supplier_id"].tolist()
            ),
            "unit_cost": unit_cost,
            "list_price": list_price,
            "brand": random.choice(brands),
            "launch_date": launch_date,
            "discontinued_date": discontinued,
            "is_active": discontinued is None,
        })

    df = pd.DataFrame(rows)

    # Legacy products with missing cost
    indexes = np.random.choice(
        df.index,
        size=int(len(df) * 0.02),
        replace=False
    )

    df.loc[indexes, "unit_cost"] = np.nan

    # Duplicate SKU issue
    duplicate_indexes = np.random.choice(
        df.index,
        size=int(len(df) * 0.01),
        replace=False
    )

    for index in duplicate_indexes:
        if index > 0:
            df.loc[index, "sku"] = df.loc[index - 1, "sku"]

    return df


def save(df, filename):
    path = OUTPUT_DIR / filename
    df.to_csv(path, index=False)
    print(f"{filename:<30} {len(df):>8,} rows")


def main():

    print("Generating NexaRetail master data...\n")

    stores = generate_stores()
    warehouses = generate_warehouses()
    categories = generate_categories()
    suppliers = generate_suppliers()
    products = generate_products(
        categories=categories,
        suppliers=suppliers
    )

    save(stores, "stores.csv")
    save(warehouses, "warehouses.csv")
    save(categories, "product_categories.csv")
    save(suppliers, "suppliers.csv")
    save(products, "products.csv")

    print("\nMaster data generation complete.")


if __name__ == "__main__":
    main()
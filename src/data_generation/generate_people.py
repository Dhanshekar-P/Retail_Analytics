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


def generate_customers(n=100_000):

    states = {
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

    rows = []

    for customer_id in range(1, n + 1):

        state = random.choice(list(states))
        city = random.choice(states[state])

        rows.append({
            "customer_id": customer_id,
            "full_name": fake.name(),
            "email": fake.email(),
            "phone": fake.phone_number(),
            "city": city,
            "state": state,
            "signup_date": fake.date_between(
                start_date="-5y",
                end_date="-30d"
            ),
            "signup_channel": random.choices(
                ["online", "in-store"],
                weights=[0.65, 0.35]
            )[0],
            "date_of_birth": (
                fake.date_of_birth(
                    minimum_age=18,
                    maximum_age=75
                )
                if random.random() > 0.15
                else None
            ),
        })

    df = pd.DataFrame(rows)

    # Missing contact information
    phone_missing = np.random.choice(
        df.index,
        size=int(n * 0.10),
        replace=False
    )

    df.loc[phone_missing, "phone"] = None

    # City naming inconsistency
    bangalore = df["city"] == "Bengaluru"
    df.loc[
        bangalore & (np.random.rand(n) < 0.5),
        "city"
    ] = "Bangalore"

    # Duplicate customer records
    duplicate_count = int(n * 0.002)

    duplicate_indexes = np.random.choice(
        df.index,
        size=duplicate_count,
        replace=False
    )

    for index in duplicate_indexes:
        if index > 0:
            df.loc[index, "email"] = df.loc[index - 1, "email"]

    return df


def generate_employees(
    n=3000,
    store_count=180,
    warehouse_count=25
):

    roles = [
        "Sales Associate",
        "Cashier",
        "Store Manager",
        "Warehouse Associate",
        "Warehouse Manager",
        "Regional Manager",
    ]

    rows = []

    for employee_id in range(1, n + 1):

        # Most employees belong to stores.
        if random.random() < 0.80:

            store_id = random.randint(1, store_count)
            warehouse_id = None

        else:

            store_id = None
            warehouse_id = random.randint(1, warehouse_count)

        hire_date = fake.date_between(
            start_date="-7y",
            end_date="-30d"
        )

        terminated = random.random() < 0.10

        termination_date = (
            fake.date_between(
                start_date=hire_date,
                end_date="-10d"
            )
            if terminated
            else None
        )

        rows.append({
            "employee_id": employee_id,
            "full_name": fake.name(),
            "role": random.choice(roles),
            "store_id": store_id,
            "warehouse_id": warehouse_id,
            "manager_id": None,
            "hire_date": hire_date,
            "termination_date": termination_date,
            "is_active": not terminated,
        })

    df = pd.DataFrame(rows)

    # Build manager hierarchy
    employee_ids = df["employee_id"].to_numpy()

    for index in df.index:

        if df.loc[index, "employee_id"] > 10:

            manager_candidates = employee_ids[
                employee_ids != df.loc[index, "employee_id"]
            ]

            df.loc[index, "manager_id"] = random.choice(
                manager_candidates
            )

    return df


def generate_loyalty(customers, percentage=0.60):

    count = int(len(customers) * percentage)

    selected = customers.sample(
        n=count,
        random_state=SEED
    )

    tiers = np.random.choice(
        ["Silver", "Gold", "Platinum"],
        size=count,
        p=[0.55, 0.32, 0.13]
    )

    df = pd.DataFrame({
        "loyalty_id": range(1, count + 1),
        "customer_id": selected["customer_id"].values,
        "enrollment_date": pd.to_datetime(
            selected["signup_date"]
        ) + pd.to_timedelta(
            np.random.randint(0, 365, count),
            unit="D"
        ),
        "tier": tiers,
        "points_balance": np.random.randint(
            0, 15000, count
        ),
        "points_expired_ytd": np.random.randint(
            0, 2000, count
        ),
    })

    # Intentional edge case
    negative_count = max(1, int(count * 0.005))

    negative_indexes = np.random.choice(
        df.index,
        size=negative_count,
        replace=False
    )

    df.loc[
        negative_indexes,
        "points_balance"
    ] = -50

    return df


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

    print("Generating customer and employee data...\n")

    customers = generate_customers()

    employees = generate_employees()

    loyalty = generate_loyalty(customers)

    save(customers, "customers.csv")
    save(employees, "employees.csv")
    save(loyalty, "customer_loyalty.csv")

    print("\nGeneration complete.")


if __name__ == "__main__":
    main()
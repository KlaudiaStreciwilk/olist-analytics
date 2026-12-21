import os
import time
from pathlib import Path

import pandas as pd
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
url = os.getenv("DATABASE_URL").replace("postgresql://", "postgresql+psycopg://", 1)
engine = create_engine(url)

raw_dir = Path("data/raw")

with engine.begin() as conn:
    conn.execute(text("CREATE SCHEMA IF NOT EXISTS raw"))

for file in sorted(raw_dir.glob("*.csv")):
    table = file.stem.replace("olist_", "").replace("_dataset", "")
    start = time.time()
    df = pd.read_csv(file)
    df.to_sql(
        table,
        engine,
        schema="raw",
        if_exists="replace",
        index=False,
        chunksize=5000,
        method="multi",
    )
    print(f"{table}: {len(df)} wierszy ({time.time() - start:.0f} s)")

print("Gotowe!")
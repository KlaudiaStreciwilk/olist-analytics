
from pathlib import Path
import pandas as pd

raw = Path("data/raw")

for file in sorted(raw.glob("*.csv")):
    df = pd.read_csv(file)
    print(f"{file.name}: {len(df)} wierszy, {len(df.columns)} kolumn")
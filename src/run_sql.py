import os
import sys
from pathlib import Path

from dotenv import load_dotenv
from sqlalchemy import create_engine

load_dotenv()
url = os.getenv("DATABASE_URL").replace("postgresql://", "postgresql+psycopg://", 1)
engine = create_engine(url)

path = Path(sys.argv[1])
sql = path.read_text(encoding="utf-8")
statements = [s.strip() for s in sql.split(";") if s.strip()]

with engine.begin() as conn:
    for stmt in statements:
        conn.exec_driver_sql(stmt)

print(f"{path.name}: wykonano {len(statements)} poleceń.")
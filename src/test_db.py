import os
from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
url = os.getenv("DATABASE_URL").replace("postgresql://", "postgresql+psycopg://", 1)
engine = create_engine(url)

with engine.connect() as conn:
    wersja = conn.execute(text("SELECT version()")).scalar()
    print("Połączono!", wersja)
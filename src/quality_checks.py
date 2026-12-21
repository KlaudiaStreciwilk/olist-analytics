import os

from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
url = os.getenv("DATABASE_URL").replace("postgresql://", "postgresql+psycopg://", 1)
engine = create_engine(url)

checks = {
    "Powtórzone ID zamówień":
        "SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM raw.orders",

    "Zamówienia 'delivered' bez daty dostarczenia":
        """SELECT COUNT(*) FROM raw.orders
           WHERE order_status = 'delivered'
             AND order_delivered_customer_date IS NULL""",

    "Dostawa wcześniej niż zakup":
        """SELECT COUNT(*) FROM raw.orders
           WHERE order_delivered_customer_date::timestamp
                 < order_purchase_timestamp::timestamp""",

    "Pozycje zamówień z nieistniejącym produktem":
        """SELECT COUNT(*) FROM raw.order_items i
           LEFT JOIN raw.products p ON p.product_id = i.product_id
           WHERE p.product_id IS NULL""",

    "Produkty bez kategorii":
        "SELECT COUNT(*) FROM raw.products WHERE product_category_name IS NULL",

    "Powtórzone ID opinii":
        "SELECT COUNT(*) - COUNT(DISTINCT review_id) FROM raw.order_reviews",

    "Płatności o wartości 0":
        "SELECT COUNT(*) FROM raw.order_payments WHERE payment_value = 0",

    "Kategorie bez tłumaczenia na angielski":
        """SELECT COUNT(DISTINCT p.product_category_name) FROM raw.products p
           LEFT JOIN raw.product_category_name_translation t
             ON t.product_category_name = p.product_category_name
           WHERE p.product_category_name IS NOT NULL
             AND t.product_category_name IS NULL""",
}

print("RAPORT JAKOŚCI DANYCH\n")
with engine.connect() as conn:
    for name, sql in checks.items():
        try:
            result = conn.execute(text(sql)).scalar()
            status = "OK" if result == 0 else "UWAGA"
            print(f"[{status:5}] {name}: {result}")
        except Exception as e:
            conn.rollback()
            print(f"[BŁĄD ] {name}: {e.__class__.__name__}")
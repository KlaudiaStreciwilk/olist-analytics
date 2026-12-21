import os

from dotenv import load_dotenv
from sqlalchemy import create_engine, text

load_dotenv()
url = os.getenv("DATABASE_URL").replace("postgresql://", "postgresql+psycopg://", 1)
engine = create_engine(url, pool_pre_ping=True)


def scalar(sql):
    with engine.connect() as conn:
        return conn.execute(text(sql)).scalar()


def test_orders_are_unique():
    assert scalar("SELECT COUNT(*) - COUNT(DISTINCT order_id) FROM clean.orders") == 0


def test_every_product_has_category():
    assert scalar("SELECT COUNT(*) FROM clean.products WHERE category IS NULL") == 0


def test_no_undefined_payments():
    assert scalar("SELECT COUNT(*) FROM clean.payments WHERE payment_type = 'not_defined'") == 0


def test_items_reference_existing_products():
    assert scalar("""
        SELECT COUNT(*) FROM clean.order_items i
        LEFT JOIN clean.products p USING (product_id)
        WHERE p.product_id IS NULL
    """) == 0


def test_delivery_not_before_purchase():
    assert scalar("SELECT COUNT(*) FROM clean.orders WHERE delivered_at < purchased_at") == 0


def test_prices_are_positive():
    assert scalar("SELECT COUNT(*) FROM clean.order_items WHERE price <= 0") == 0


def test_review_scores_in_range():
    assert scalar("SELECT COUNT(*) FROM clean.reviews WHERE review_score NOT BETWEEN 1 AND 5") == 0


def test_bad_review_rate_is_reasonable():
    rate = scalar("SELECT AVG(bad_review::int) FROM clean.ml_features")
    assert 0.05 < rate < 0.30
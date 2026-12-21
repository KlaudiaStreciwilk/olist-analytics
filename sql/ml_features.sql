DROP TABLE IF EXISTS clean.ml_features;

CREATE TABLE clean.ml_features AS
WITH items AS (
    SELECT
        i.order_id,
        COUNT(*) AS n_items,
        COUNT(DISTINCT i.product_id) AS n_products,
        COUNT(DISTINCT i.seller_id) AS n_sellers,
        SUM(i.price) AS total_price,
        SUM(i.freight_value) AS total_freight,
        (ARRAY_AGG(p.category ORDER BY i.price DESC))[1] AS main_category,
        AVG(p.weight_g) AS avg_weight_g,
        AVG(p.photos_qty) AS avg_photos
    FROM clean.order_items i
    JOIN clean.products p USING (product_id)
    GROUP BY i.order_id
),
distances AS (
    SELECT
        i.order_id,
        AVG(2 * 6371 * ASIN(SQRT(
            POWER(SIN(RADIANS(gs.lat - gc.lat) / 2), 2)
            + COS(RADIANS(gc.lat)) * COS(RADIANS(gs.lat))
            * POWER(SIN(RADIANS(gs.lng - gc.lng) / 2), 2)
        ))) AS distance_km,
        BOOL_AND(s.state = c.state) AS same_state
    FROM clean.order_items i
    JOIN clean.orders o USING (order_id)
    JOIN clean.customers c USING (customer_id)
    JOIN clean.sellers s USING (seller_id)
    LEFT JOIN clean.geolocation gc ON gc.zip_prefix = c.zip_prefix
    LEFT JOIN clean.geolocation gs ON gs.zip_prefix = s.zip_prefix
    GROUP BY i.order_id
),
pay AS (
    SELECT
        order_id,
        (ARRAY_AGG(payment_type ORDER BY payment_value DESC))[1] AS main_payment,
        MAX(payment_installments) AS installments,
        COUNT(DISTINCT payment_type) AS n_payment_types
    FROM clean.payments
    GROUP BY order_id
),
score AS (
    SELECT order_id, AVG(review_score) AS score
    FROM clean.reviews
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.purchased_at,
    c.state AS customer_state,
    EXTRACT(EPOCH FROM (o.estimated_delivery_at - o.purchased_at)) / 86400 AS promised_days,
    it.n_items,
    it.n_products,
    it.n_sellers,
    it.total_price,
    it.total_freight,
    it.total_freight / NULLIF(it.total_price + it.total_freight, 0) AS freight_ratio,
    it.main_category,
    it.avg_weight_g,
    it.avg_photos,
    d.distance_km,
    d.same_state,
    pay.main_payment,
    pay.installments,
    pay.n_payment_types,
    EXTRACT(DOW FROM o.purchased_at) AS purchase_dow,
    EXTRACT(MONTH FROM o.purchased_at) AS purchase_month,
    (sc.score <= 2) AS bad_review
FROM clean.orders o
JOIN clean.customers c USING (customer_id)
JOIN items it USING (order_id)
JOIN distances d USING (order_id)
JOIN score sc USING (order_id)
LEFT JOIN pay USING (order_id);
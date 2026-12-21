DROP SCHEMA IF EXISTS clean CASCADE;
CREATE SCHEMA clean;

-- Tłumaczenia kategorii: dopisujemy 2 brakujące i kategorię unknown
CREATE TABLE clean.category_translation AS
SELECT product_category_name, product_category_name_english
FROM raw.product_category_name_translation
UNION ALL
SELECT * FROM (VALUES
    ('portateis_cozinha_e_preparadores_de_alimentos', 'portable_kitchen_appliances'),
    ('pc_gamer', 'pc_gamer'),
    ('unknown', 'unknown')
) AS extra(product_category_name, product_category_name_english);

-- Produkty: brak kategorii zamieniamy na unknown
CREATE TABLE clean.products AS
SELECT
    p.product_id,
    COALESCE(p.product_category_name, 'unknown') AS category_pt,
    t.product_category_name_english AS category,
    p.product_name_lenght AS name_length,
    p.product_description_lenght AS description_length,
    p.product_photos_qty AS photos_qty,
    p.product_weight_g AS weight_g,
    p.product_length_cm AS length_cm,
    p.product_height_cm AS height_cm,
    p.product_width_cm AS width_cm
FROM raw.products p
LEFT JOIN clean.category_translation t
    ON t.product_category_name = COALESCE(p.product_category_name, 'unknown');
ALTER TABLE clean.products ADD PRIMARY KEY (product_id);

-- Zamówienia: daty jako prawdziwe daty i flaga poprawności dostawy
CREATE TABLE clean.orders AS
SELECT
    order_id,
    customer_id,
    order_status,
    CAST(order_purchase_timestamp AS timestamp) AS purchased_at,
    CAST(order_approved_at AS timestamp) AS approved_at,
    CAST(order_delivered_carrier_date AS timestamp) AS shipped_at,
    CAST(order_delivered_customer_date AS timestamp) AS delivered_at,
    CAST(order_estimated_delivery_date AS timestamp) AS estimated_delivery_at,
    (order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL) AS delivery_data_ok
FROM raw.orders;
ALTER TABLE clean.orders ADD PRIMARY KEY (order_id);

-- Pozycje zamówień
CREATE TABLE clean.order_items AS
SELECT
    order_id,
    order_item_id,
    product_id,
    seller_id,
    CAST(shipping_limit_date AS timestamp) AS shipping_limit_at,
    price,
    freight_value
FROM raw.order_items;
ALTER TABLE clean.order_items ADD PRIMARY KEY (order_id, order_item_id);

-- Płatności: bez typu not_defined
CREATE TABLE clean.payments AS
SELECT order_id, payment_sequential, payment_type, payment_installments, payment_value
FROM raw.order_payments
WHERE payment_type <> 'not_defined';

-- Opinie: klucz to para (opinia, zamówienie)
CREATE TABLE clean.reviews AS
SELECT DISTINCT ON (review_id, order_id)
    review_id,
    order_id,
    review_score,
    review_comment_title AS comment_title,
    review_comment_message AS comment_message,
    CAST(review_creation_date AS timestamp) AS created_at,
    CAST(review_answer_timestamp AS timestamp) AS answered_at
FROM raw.order_reviews
ORDER BY review_id, order_id;
ALTER TABLE clean.reviews ADD PRIMARY KEY (review_id, order_id);

-- Klienci
CREATE TABLE clean.customers AS
SELECT
    customer_id,
    customer_unique_id,
    customer_zip_code_prefix AS zip_prefix,
    customer_city AS city,
    customer_state AS state
FROM raw.customers;
ALTER TABLE clean.customers ADD PRIMARY KEY (customer_id);

-- Sprzedawcy
CREATE TABLE clean.sellers AS
SELECT
    seller_id,
    seller_zip_code_prefix AS zip_prefix,
    seller_city AS city,
    seller_state AS state
FROM raw.sellers;
ALTER TABLE clean.sellers ADD PRIMARY KEY (seller_id);

-- Geolokalizacja: z miliona wierszy robimy jeden punkt na kod pocztowy
CREATE TABLE clean.geolocation AS
SELECT
    geolocation_zip_code_prefix AS zip_prefix,
    AVG(geolocation_lat) AS lat,
    AVG(geolocation_lng) AS lng,
    MIN(geolocation_state) AS state
FROM raw.geolocation
GROUP BY geolocation_zip_code_prefix;
ALTER TABLE clean.geolocation ADD PRIMARY KEY (zip_prefix);
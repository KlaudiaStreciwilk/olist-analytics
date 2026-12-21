# Olist Analytics

End-to-end data project on the Brazilian E-Commerce Public Dataset by Olist (~100k orders, 9 related tables).

## Goals
- Load raw CSV data into a relational database and check data quality
- Analyze sales, delivery times and customer reviews with SQL and Python
- Forecast sales (time series)
- Predict late deliveries and negative reviews (machine learning)
- Classify customer reviews with an AI model
- Automated tests and CI with GitHub Actions

## Status
- [x] Project setup and data check
- [ ] Database and data quality checks
- [x] Exploratory analysis
- [ ] Sales forecasting
- [x] ML models
- [ ] AI review classification
- [ ] Tests and CI

## Data
Download the dataset from Kaggle and extract the CSV files to `data/raw/`.

## Setup
    python -m venv .venv
    .venv\Scripts\activate
    pip install pandas sqlalchemy jupyter
    python src/check_data.py
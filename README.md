# Product Sales Analytics: Price, Reviews & Revenue

## Introduction

> Does a better-rated product actually sell more, or is price the only thing that really moves the needle?

This project looks at a 1,000-product e-commerce catalog and tries to answer that question using 12 months of sales data. Instead of just eyeballing the CSV, the data is cleaned in Python, pushed into a proper MySQL database, queried with SQL, and finally summarized in an Excel dashboard.

From a business point of view, this helps to:

- Figure out whether price, review score, or category is actually driving revenue
- Compare performance across categories, price ranges and review tiers
- Give a simple dashboard that a non-technical person can open and understand without touching any code

---

## Objective

To analyze 12 months of product-level sales data and figure out what's really driving revenue, then put the whole thing together as a Python + MySQL + Excel pipeline so it can be re-run on new data later.

---

## Architecture Pipeline

```
Raw CSV (wide format: 1 row per product, 12 monthly sales columns)
        │
        ▼
  Python (pandas) - clean + reshape (melt) into long format
        │
        ▼
  MySQL - products + monthly_sales tables (SQLAlchemy)
        │
        ▼
  SQL - views, window functions, aggregations (Phase IV)
        │
        ▼
  Excel Dashboard - formula driven summary + charts
        │
        ▼
  Business Insights
```

---

## Phase I: Exploratory Data Analysis (EDA)

Done using `pandas`, `numpy`, `matplotlib` and `seaborn` only. The raw CSV is checked for nulls/duplicates, then reshaped from wide format (`sales_month_1` ... `sales_month_12`) into a long `product_id, month, units_sold` format using `melt()`, since that's a lot easier to work with once it's inside a database.

[Product_Sales_EDA.ipynb](notebooks/Product_Sales_EDA.ipynb)

---

## Phase II: Database & Schema Design

The cleaned data is normalized into two tables in **MySQL** instead of staying as one flat file:

- **`products` table:** `product_id` (Primary Key), `product_name`, `category`, `price`, `review_score`, `review_count`
- **`monthly_sales` table:** `sale_id` (Primary Key), `product_id` (Foreign Key), `month`, `units_sold`, `revenue`

Schema: [sql/schema.sql](sql/schema.sql)

---

## Phase III: Loading Data into MySQL

The cleaned dataframes are pushed into MySQL using `SQLAlchemy`, at the end of the notebook.

```python
from sqlalchemy import create_engine

engine = create_engine('mysql+pymysql://root:yourpassword@localhost/ecommerce_sales')

products_df.to_sql(name='products', con=engine, if_exists='replace', index=False)
sales_df.to_sql(name='monthly_sales', con=engine, if_exists='replace', index=False)
```

---

## Phase IV: SQL Analysis

All the actual analysis logic lives in SQL, run against the MySQL tables.

1. Top 5 products per category, using `RANK() OVER (PARTITION BY ...)`:

```sql
CREATE VIEW product_revenue AS
SELECT p.product_id, p.product_name, p.category, SUM(ms.revenue) AS total_revenue
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY p.product_id, p.product_name, p.category;

SELECT *
FROM (
    SELECT product_id, product_name, category, total_revenue,
           RANK() OVER (PARTITION BY category ORDER BY total_revenue DESC) AS rank_in_cat
    FROM product_revenue
) ranked
WHERE rank_in_cat <= 5;
```

2. Price band performance, using conditional aggregation:

```sql
SELECT
    CASE
        WHEN p.price < 100 THEN '1. Budget (<$100)'
        WHEN p.price < 250 THEN '2. Mid ($100-249)'
        WHEN p.price < 400 THEN '3. Premium ($250-399)'
        ELSE '4. Luxury ($400+)'
    END AS price_band,
    COUNT(DISTINCT p.product_id) AS num_products,
    ROUND(SUM(ms.revenue) / COUNT(DISTINCT p.product_id), 2) AS avg_revenue_per_product
FROM products p
JOIN monthly_sales ms ON p.product_id = ms.product_id
GROUP BY price_band;
```

Full query file: [sql/analysis_queries.sql](sql/analysis_queries.sql)

---

## Phase V: Excel Dashboard

The query results are summarized into a 7-sheet Excel workbook — everything is formula driven (`SUMIF`, `COUNTIF`, `AVERAGEIF`), nothing is pasted in as a static number, so it recalculates if the raw data changes.

- `Dashboard` — KPI cards + 4 charts (category revenue, monthly trend, price band, review tier)
- `Raw_Data` — all 1,000 products with computed total revenue, price band and review tier
- `Monthly_Sales` — 12,000-row long format sales data
- `Category_Summary`, `Price_Band_Summary`, `Review_Tier_Summary`, `Monthly_Trend` — supporting summary tables that feed the charts

[excel/Product_Sales_Dashboard.xlsx](excel/Product_Sales_Dashboard.xlsx)

---

## Phase VI: Business Insights

### The Business Questions

1. **Price vs Reviews:** does a better-reviewed product actually sell more, or is price doing all the work?
2. **Category Leaderboard:** which categories are bringing in the most revenue?
3. **Pricing Ceiling:** does raising the price kill demand, or is there room to push higher?
4. **Seasonality:** is there one peak month for the whole company, or does it vary?
5. **Merchandising Shortlist:** which products should get more attention (or be cut)?

### What the data actually shows

- **Price vs Reviews:** Price correlates with revenue at **r = 0.95**, basically a straight line. Review score correlates with revenue at just **r = 0.028** — practically nothing. Average revenue per product barely moves across review tiers (~$1.44M for "Poor" vs ~$1.49M for "Excellent").
  - *Takeaway:* don't assume improving reviews will move revenue on its own — price is doing almost all the work here.

![Price vs Review Score](assets/03_price_vs_review.png)

- **Category Leaderboard:** **Books** leads with **$236.8M**, followed closely by **Sports** ($232.6M) and **Toys** ($230.2M). **Home & Kitchen** trails at **$178.4M**, even though its average price isn't much lower than the top categories.
  - *Takeaway:* Home & Kitchen and Clothing are worth a closer look — their underperformance isn't really explained by price or reviews.

![Revenue by Category](assets/02_category_revenue.png)

- **Pricing Ceiling:** Average revenue per product goes from **~$327K** (Budget, <$100) up to **~$2.73M** (Luxury, $400+) — over 8x — and there's no sign of demand falling off at the top end.
  - *Takeaway:* there's probably room to test moderate price increases on mid-tier products.

![Average Revenue by Price Band](assets/04_price_band_performance.png)

- **Seasonality:** Company-wide, month 10 brings in the most revenue and month 6 the least, but the gap between them is small (~10%). Nothing dramatic — no single "peak season" really stands out.

![Monthly Revenue Trend](assets/01_monthly_revenue_trend.png)

- **Merchandising Shortlist:** the top 10 and bottom 10 products by revenue span multiple categories and price points, not just one — reinforcing that price is the stronger individual signal, not category.

![Top 10 Products by Revenue](assets/05_top_products.png)
![Average Revenue by Review Tier](assets/06_review_tier_performance.png)

---

## Technical Skills Demonstrated

- **Python:** data cleaning, wide-to-long reshaping (`melt`), correlation analysis, chart generation using `pandas`, `numpy`, `matplotlib`, `seaborn`.
- **Data Engineering:** relational schema design (Primary/Foreign Keys), loading dataframes into MySQL with `SQLAlchemy`.
- **SQL (MySQL):** window functions (`RANK() OVER PARTITION BY`), views, CTEs-style subqueries, conditional aggregation (`CASE WHEN`).
- **Excel:** formula-driven dashboard (`SUMIF`/`COUNTIF`/`AVERAGEIF`), native charts, no hardcoded numbers.
- **Business Communication:** turning correlation numbers into recommendations someone outside the data team could actually act on.

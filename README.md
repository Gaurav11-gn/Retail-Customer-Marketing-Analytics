# Retail Customer & Marketing Analytics
How can a retailer improve customer retention, purchase frequency and promotion effectiveness using transaction data?

**Data:** Dunnhumby, The Complete Journey (first seven tables). **Tools:** MySQL 8, Python, Power BI.

## Status
| Part | State |
|---|---|
| Business requirements | Written |
| SQL and notebooks | Written; tested on small made-up data only (SQL on MariaDB, not MySQL 8) |
| Power BI | Measures and build guide written, untested; the .pbix is not built |
| HTML dashboard | `python python/build_dashboard.py` writes reports/dashboard.html; tested on made-up data only |
| Findings and recommendations | Not started: need results from the real data |

## Data model
```mermaid
erDiagram
  dim_household ||--o{ fact_transactions : makes
  dim_product ||--o{ fact_transactions : contains
  dim_household ||--o{ bridge_household_campaign : assigned
  dim_campaign ||--o{ bridge_household_campaign : targets
  dim_household ||--o{ fact_coupon_redemption : redeems
  dim_campaign ||--o{ fact_coupon_redemption : during
  dim_campaign ||--o{ bridge_coupon_product : offers
  dim_product ||--o{ bridge_coupon_product : covered
```

## Reproduce
1. Put the seven CSV files in `dataset/`.
2. `pip install -r requirements.txt`
3. From the `python` folder run notebooks 01 to 04. Resolve problems found by 01 first.
4. From the repository root: `mysql --local-infile=1 -u root -p < sql/01_create_database.sql`, then 02, 03, **05, then 04**.
5. Follow `powerbi/dashboard_build_guide.md`.

## Limitations
Frequent-shopper households; relative days, not dates; no product cost; demographics for a subset; campaigns not randomised.

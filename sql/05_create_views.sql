-- Run BEFORE 04. KPI logic lives here once; queries and Power BI reuse it.
USE retail_customer_analytics;

CREATE OR REPLACE VIEW v_basket AS
SELECT basket_id, household_key, MIN(day) AS day, SUM(sales_value) AS basket_value,
       COUNT(DISTINCT product_id) AS distinct_products
FROM fact_transactions GROUP BY basket_id, household_key;

CREATE OR REPLACE VIEW v_household AS
SELECT household_key, SUM(basket_value) AS total_sales, COUNT(*) AS baskets,
       AVG(basket_value) AS avg_basket_value, MIN(day) AS first_day, MAX(day) AS last_day,
       COUNT(DISTINCT day) AS purchase_days
FROM v_basket GROUP BY household_key;

CREATE OR REPLACE VIEW v_weekly_sales AS
SELECT week_no, SUM(sales_value) AS total_sales, COUNT(DISTINCT basket_id) AS baskets,
       COUNT(DISTINCT household_key) AS active_households, COUNT(DISTINCT day) AS days_observed
FROM fact_transactions GROUP BY week_no;

CREATE OR REPLACE VIEW v_product_sales AS
SELECT p.product_id, p.department, p.brand, p.commodity_desc, p.sub_commodity_desc,
       SUM(t.sales_value) AS total_sales, COUNT(DISTINCT t.household_key) AS households
FROM fact_transactions t JOIN dim_product p ON p.product_id = t.product_id
GROUP BY p.product_id, p.department, p.brand, p.commodity_desc, p.sub_commodity_desc;

-- RFM. Reference day = last day in the data. CUME_DIST gives tied values the same score.
CREATE OR REPLACE VIEW v_rfm AS
WITH base AS (
  SELECT household_key, (SELECT MAX(day) FROM fact_transactions) - last_day AS recency,
         baskets AS frequency, total_sales AS monetary
  FROM v_household),
s AS (
  SELECT base.*,
    CEIL(ROUND(5 * CUME_DIST() OVER (ORDER BY recency DESC), 9)) AS r_score,
    CEIL(ROUND(5 * CUME_DIST() OVER (ORDER BY frequency), 9)) AS f_score,
    CEIL(ROUND(5 * CUME_DIST() OVER (ORDER BY monetary), 9)) AS m_score
  FROM base)
SELECT s.*, CASE
    WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
    WHEN r_score >= 3 AND f_score >= 4 THEN 'Loyal Customers'
    WHEN r_score >= 3 AND (f_score = 3 OR m_score >= 3) THEN 'Potential Loyalists'
    WHEN r_score >= 3 THEN 'New or Low-Frequency'
    WHEN f_score >= 3 OR m_score >= 3 THEN 'At-Risk'
    ELSE 'Hibernating' END AS segment
FROM s;

-- Household redemption rate: assigned households that redeemed / assigned households.
CREATE OR REPLACE VIEW v_campaign_redemption AS
SELECT c.campaign, c.description, c.start_day, c.end_day,
       COUNT(b.household_key) AS assigned_households,
       COUNT(r.household_key) AS redeeming_households,
       COUNT(r.household_key) / NULLIF(COUNT(b.household_key), 0) AS household_redemption_rate
FROM dim_campaign c
LEFT JOIN bridge_household_campaign b ON b.campaign = c.campaign
LEFT JOIN (SELECT DISTINCT household_key, campaign FROM fact_coupon_redemption) r
  ON r.household_key = b.household_key AND r.campaign = b.campaign
GROUP BY c.campaign, c.description, c.start_day, c.end_day;

CREATE OR REPLACE VIEW v_product_repeat AS
SELECT product_id, COUNT(*) AS buying_households, SUM(purchase_days >= 2) AS repeat_households,
       SUM(purchase_days >= 2) / COUNT(*) AS repeat_rate
FROM (SELECT product_id, household_key, COUNT(DISTINCT day) AS purchase_days
      FROM fact_transactions WHERE quantity > 0
      GROUP BY product_id, household_key) x
GROUP BY product_id;

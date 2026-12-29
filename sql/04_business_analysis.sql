-- Run after 05. Each query states: Q (question), Logic, Read (how to interpret), Act.
-- Do not write findings until you have run the query on the real data.
USE retail_customer_analytics;

-- ===== A. SALES =====
-- A1 Q: How big is the business? Logic: aggregate from one row per basket.
-- Read: sales value, not profit. Act: baseline for every later KPI.
SELECT SUM(basket_value) AS total_sales, COUNT(*) AS baskets,
       COUNT(DISTINCT household_key) AS households, AVG(basket_value) AS avg_basket_value
FROM v_basket;

-- A2 Q: What drives weekly change? Logic: LAG compares with the previous week; SUM OVER is a running total.
-- Read: check days_observed (partial weeks) and whether households, trips or basket value moved.
-- Act: low households -> reactivation; low trips -> frequency; low basket -> cross-sell.
SELECT week_no, total_sales, days_observed, active_households,
       baskets / active_households AS trips_per_household,
       total_sales / baskets AS avg_basket_value,
       total_sales - LAG(total_sales) OVER (ORDER BY week_no) AS change_vs_prior_week,
       SUM(total_sales) OVER (ORDER BY week_no) AS running_total
FROM v_weekly_sales ORDER BY week_no;

-- A3 Q: Which departments matter? Logic: window SUM gives the grand total for the share.
-- Read: large share = where availability matters most. Act: prioritise category reviews.
SELECT department, SUM(total_sales) AS sales,
       ROUND(100 * SUM(total_sales) / SUM(SUM(total_sales)) OVER (), 2) AS share_pct,
       DENSE_RANK() OVER (ORDER BY SUM(total_sales) DESC) AS sales_rank
FROM v_product_sales GROUP BY department ORDER BY sales DESC;

-- A4 Q: Top 10 and bottom 10 products? Logic: rank both ways; require 50+ households to avoid rare items.
-- Read: bottom means low among reasonably common products. Act: review range and placement.
WITH ranked AS (
  SELECT v.*, ROW_NUMBER() OVER (ORDER BY total_sales DESC, product_id) AS from_top,
         ROW_NUMBER() OVER (ORDER BY total_sales, product_id) AS from_bottom
  FROM v_product_sales v WHERE households >= 50)
SELECT product_id, department, commodity_desc, total_sales, from_top, from_bottom
FROM ranked WHERE from_top <= 10 OR from_bottom <= 10 ORDER BY total_sales DESC;

-- A5 Q: How large are baskets? Logic: CASE buckets. Read: many small baskets = top-up shopping.
-- Act: test multi-buy or cross-sell offers.
SELECT CASE WHEN distinct_products = 1 THEN '1' WHEN distinct_products <= 5 THEN '2-5'
            WHEN distinct_products <= 15 THEN '6-15' ELSE '16+' END AS products_in_basket,
       COUNT(*) AS baskets, SUM(basket_value) AS sales
FROM v_basket GROUP BY products_in_basket ORDER BY MIN(distinct_products);

-- ===== B. CUSTOMERS =====
-- B1 Q: How concentrated is spend? Logic: NTILE puts households into five equal groups.
-- Read: group 1 = top 20%. Act: a high share means protecting these households first.
WITH q AS (SELECT total_sales, baskets, NTILE(5) OVER (ORDER BY total_sales DESC, household_key) AS spend_group
           FROM v_household)
SELECT spend_group, COUNT(*) AS households, SUM(total_sales) AS sales,
       ROUND(100 * SUM(total_sales) / SUM(SUM(total_sales)) OVER (), 2) AS share_pct,
       AVG(baskets) AS avg_baskets
FROM q GROUP BY spend_group ORDER BY spend_group;

-- B2 Q: Who are the top households? Logic: RANK leaves gaps after ties. Act: loyalty recognition list.
SELECT household_key, total_sales, baskets, avg_basket_value,
       RANK() OVER (ORDER BY total_sales DESC) AS spend_rank
FROM v_household ORDER BY spend_rank LIMIT 50;

-- ===== C. RFM =====
-- Q: Whom to protect or win back? Read: size and sales share of each segment. Act: one test per segment.
SELECT segment, COUNT(*) AS households, AVG(recency) AS avg_recency_days, AVG(frequency) AS avg_baskets,
       SUM(monetary) AS sales, ROUND(100 * SUM(monetary) / SUM(SUM(monetary)) OVER (), 2) AS share_pct
FROM v_rfm GROUP BY segment ORDER BY sales DESC;

-- ===== D. RETENTION =====
-- D1 Q: What share return? Logic: conditional aggregation over whole window.
-- Read: likely high for a frequent-shopper panel; use D3 for real movement.
SELECT COUNT(*) AS households, SUM(purchase_days >= 2) AS returning_households,
       SUM(purchase_days >= 2) / COUNT(*) AS repeat_purchase_rate
FROM v_household;

-- D2 Q: How long between visits? Logic: LEAD finds the next visit day.
-- Read: households with long average gaps vs the rest. Act: set the reactivation trigger.
WITH visits AS (SELECT DISTINCT household_key, day FROM fact_transactions),
gaps AS (SELECT household_key, LEAD(day) OVER (PARTITION BY household_key ORDER BY day) - day AS gap FROM visits)
SELECT household_key, AVG(gap) AS avg_gap_days, MAX(gap) AS longest_gap_days, COUNT(gap) AS intervals
FROM gaps WHERE gap IS NOT NULL GROUP BY household_key HAVING COUNT(gap) >= 3
ORDER BY avg_gap_days DESC;

-- D3 Q: Do households stay active? Logic: 28-day periods; incomplete last period excluded.
-- Cohort = period first seen, NOT acquisition. Act: investigate where retention steps down.
WITH active AS (
  SELECT DISTINCT household_key, FLOOR((day - 1) / 28) + 1 AS period FROM fact_transactions
  WHERE day <= (SELECT FLOOR(MAX(day) / 28) * 28 FROM fact_transactions)),
cohort AS (SELECT household_key, MIN(period) AS cohort_period FROM active GROUP BY household_key),
size AS (SELECT cohort_period, COUNT(*) AS cohort_size FROM cohort GROUP BY cohort_period)
SELECT c.cohort_period, a.period - c.cohort_period AS periods_since_first,
       COUNT(*) AS active_households, s.cohort_size, COUNT(*) / s.cohort_size AS retention
FROM active a JOIN cohort c ON c.household_key = a.household_key
JOIN size s ON s.cohort_period = c.cohort_period
GROUP BY c.cohort_period, periods_since_first, s.cohort_size
ORDER BY c.cohort_period, periods_since_first;

-- D4 Q: Do segments stay active LATER? Logic: segment on past data only (up to max day - 168),
-- then check activity afterwards. Using full-period RFM here would be circular.
WITH cut AS (SELECT MAX(day) - 168 AS d FROM fact_transactions),
base AS (SELECT household_key, (SELECT d FROM cut) - MAX(day) AS recency, COUNT(DISTINCT basket_id) AS f
         FROM fact_transactions WHERE day <= (SELECT d FROM cut) GROUP BY household_key),
s AS (SELECT household_key, CUME_DIST() OVER (ORDER BY recency DESC) AS r, CUME_DIST() OVER (ORDER BY f) AS fr
      FROM base),
later AS (SELECT DISTINCT household_key FROM fact_transactions WHERE day > (SELECT d FROM cut))
SELECT CASE WHEN r > 0.5 AND fr > 0.5 THEN 'recent, frequent' WHEN r > 0.5 THEN 'recent, infrequent'
            WHEN fr > 0.5 THEN 'lapsing, frequent' ELSE 'lapsing, infrequent' END AS earlier_group,
       COUNT(*) AS households, COUNT(l.household_key) / COUNT(*) AS active_in_later_168_days
FROM s LEFT JOIN later l ON l.household_key = s.household_key
GROUP BY earlier_group;

-- ===== E. CAMPAIGNS AND COUPONS =====
-- E1 Q: Which campaigns drew redemptions? Read: household redemption rate, NOT conversion.
-- Compare within campaign type; duration and targeting differ. Act: design a holdout test.
SELECT v.*, RANK() OVER (PARTITION BY description ORDER BY household_redemption_rate DESC) AS rank_in_type
FROM v_campaign_redemption v ORDER BY description, rank_in_type;

-- E2 Q: Which households redeem? Act: compare with segments before targeting.
SELECT r.segment, COUNT(*) AS assigned_households,
       SUM(r.household_key IN (SELECT household_key FROM fact_coupon_redemption)) AS redeemers
FROM v_rfm r
WHERE r.household_key IN (SELECT household_key FROM bridge_household_campaign)
GROUP BY r.segment;

-- E3 Q: What products do each campaign's coupons cover? (availability, not use)
SELECT campaign, COUNT(DISTINCT coupon_upc) AS coupons, COUNT(DISTINCT product_id) AS products
FROM bridge_coupon_product GROUP BY campaign ORDER BY campaign;

-- E4 Q: Did spend differ after first redemption? 56 days each side, full windows only.
-- Read: before/after is NOT causal (timing, regression to the mean, overlapping campaigns).
WITH f AS (SELECT household_key, MIN(day) AS d FROM fact_coupon_redemption GROUP BY household_key)
SELECT COUNT(*) AS households, AVG(before_sales) AS avg_before, AVG(after_sales) AS avg_after
FROM (SELECT f.household_key,
        SUM(CASE WHEN t.day BETWEEN f.d - 56 AND f.d - 1 THEN t.sales_value ELSE 0 END) AS before_sales,
        SUM(CASE WHEN t.day BETWEEN f.d + 1 AND f.d + 56 THEN t.sales_value ELSE 0 END) AS after_sales
      FROM f JOIN fact_transactions t ON t.household_key = f.household_key
      WHERE f.d > 56 AND f.d + 56 <= (SELECT MAX(day) FROM fact_transactions)
      GROUP BY f.household_key) x;

-- ===== F. PRODUCTS =====
-- F1 Q: Brand type performance? Act: inform private-label strategy (no margin data).
SELECT brand, SUM(total_sales) AS sales, COUNT(*) AS products FROM v_product_sales GROUP BY brand;

-- F2 Q: Which products bring households back? Minimum 100 buying households.
SELECT r.product_id, p.commodity_desc, r.buying_households, r.repeat_rate
FROM v_product_repeat r JOIN dim_product p ON p.product_id = r.product_id
WHERE r.buying_households >= 100 ORDER BY r.repeat_rate DESC LIMIT 25;

-- F3 Q: What is bought together? Commodity level; lift > 1 = more often than chance.
-- Act: test adjacency or joint offers. Can take several minutes on the full data.
DROP TEMPORARY TABLE IF EXISTS bc, bc2, item_n, item_n2;
CREATE TEMPORARY TABLE bc (basket_id BIGINT, commodity VARCHAR(150), PRIMARY KEY (basket_id, commodity));
INSERT INTO bc SELECT DISTINCT t.basket_id, p.commodity_desc
FROM fact_transactions t JOIN dim_product p ON p.product_id = t.product_id
WHERE TRIM(p.commodity_desc) <> '';
-- MySQL cannot open one temporary table twice in a query, so copy it.
CREATE TEMPORARY TABLE bc2 LIKE bc;
INSERT INTO bc2 SELECT * FROM bc;
CREATE TEMPORARY TABLE item_n (commodity VARCHAR(150) PRIMARY KEY, n INT);
INSERT INTO item_n SELECT commodity, COUNT(*) FROM bc GROUP BY commodity;
CREATE TEMPORARY TABLE item_n2 LIKE item_n;
INSERT INTO item_n2 SELECT * FROM item_n;
SET @n = (SELECT COUNT(DISTINCT basket_id) FROM bc);
SELECT a.commodity AS item_a, b.commodity AS item_b, COUNT(*) AS baskets_together,
       COUNT(*) / @n AS support, COUNT(*) * @n / (MAX(x.n) * MAX(y.n)) AS lift
FROM bc a JOIN bc2 b ON b.basket_id = a.basket_id AND a.commodity < b.commodity
JOIN item_n x ON x.commodity = a.commodity
JOIN item_n2 y ON y.commodity = b.commodity
GROUP BY a.commodity, b.commodity
HAVING COUNT(*) >= 500
ORDER BY lift DESC LIMIT 25;

-- Run after 02. Compare the counts with notebook 01.
USE retail_customer_analytics;
SELECT 'raw rows' AS check_name, COUNT(*) AS check_value FROM raw_transaction_data
UNION ALL SELECT 'fact rows', COUNT(*) FROM fact_transactions
UNION ALL SELECT 'raw sales value', SUM(sales_value) FROM raw_transaction_data
UNION ALL SELECT 'fact sales value', SUM(sales_value) FROM fact_transactions
UNION ALL SELECT 'duplicate coupon links removed',
  (SELECT COUNT(*) FROM raw_coupon) - (SELECT COUNT(*) FROM bridge_coupon_product)
UNION ALL SELECT 'repeated basket-product keys',
  COUNT(*) - COUNT(DISTINCT basket_id, product_id) FROM fact_transactions
UNION ALL SELECT 'zero quantity lines', COUNT(*) FROM fact_transactions WHERE quantity = 0
UNION ALL SELECT 'zero or negative sales lines', COUNT(*) FROM fact_transactions WHERE sales_value <= 0
UNION ALL SELECT 'redemptions without assignment', COUNT(*) FROM fact_coupon_redemption r
  LEFT JOIN bridge_household_campaign b ON b.household_key=r.household_key AND b.campaign=r.campaign
  WHERE b.household_key IS NULL;

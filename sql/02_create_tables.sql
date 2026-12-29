-- Builds raw tables (copy of the CSVs), loads them, then builds the analytical tables.
-- Re-runnable: it drops and rebuilds its own tables. The CSV files are never changed.
-- Columns load BY POSITION: check the header order in notebook 01 first.
-- Server needs local_infile=ON:  SET GLOBAL local_infile = 1;
USE retail_customer_analytics;
SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS fact_transactions, fact_coupon_redemption, bridge_household_campaign,
  bridge_coupon_product, dim_product, dim_household, dim_campaign,
  raw_transaction_data, raw_product, raw_hh_demographic, raw_campaign_desc,
  raw_campaign_table, raw_coupon, raw_coupon_redempt;
SET FOREIGN_KEY_CHECKS = 1;

-- RAW: no keys or constraints, so nothing is rejected before we inspect it.
CREATE TABLE raw_transaction_data (household_key INT, basket_id BIGINT, day INT, product_id INT,
  quantity INT, sales_value DECIMAL(10,2), store_id INT, retail_disc DECIMAL(10,2), trans_time INT,
  week_no INT, coupon_disc DECIMAL(10,2), coupon_match_disc DECIMAL(10,2));
CREATE TABLE raw_product (product_id INT, manufacturer INT, department VARCHAR(100), brand VARCHAR(50),
  commodity_desc VARCHAR(150), sub_commodity_desc VARCHAR(150), curr_size_of_product VARCHAR(50));
CREATE TABLE raw_hh_demographic (age_desc VARCHAR(30), marital_status_code VARCHAR(10), income_desc VARCHAR(30),
  homeowner_desc VARCHAR(50), hh_comp_desc VARCHAR(50), household_size_desc VARCHAR(20),
  kid_category_desc VARCHAR(30), household_key INT);
CREATE TABLE raw_campaign_desc (description VARCHAR(20), campaign INT, start_day INT, end_day INT);
CREATE TABLE raw_campaign_table (description VARCHAR(20), household_key INT, campaign INT);
CREATE TABLE raw_coupon (coupon_upc BIGINT, product_id INT, campaign INT);
CREATE TABLE raw_coupon_redempt (household_key INT, day INT, coupon_upc BIGINT, campaign INT);

-- LOAD: the @last variable strips a Windows carriage return from the final column.
LOAD DATA LOCAL INFILE 'dataset/transaction_data.csv' INTO TABLE raw_transaction_data
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (household_key,basket_id,day,product_id,quantity,sales_value,store_id,retail_disc,trans_time,week_no,coupon_disc,@last)
  SET coupon_match_disc = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/product.csv' INTO TABLE raw_product
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (product_id,manufacturer,department,brand,commodity_desc,sub_commodity_desc,@last)
  SET curr_size_of_product = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/hh_demographic.csv' INTO TABLE raw_hh_demographic
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (age_desc,marital_status_code,income_desc,homeowner_desc,hh_comp_desc,household_size_desc,kid_category_desc,@last)
  SET household_key = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/campaign_desc.csv' INTO TABLE raw_campaign_desc
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (description,campaign,start_day,@last) SET end_day = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/campaign_table.csv' INTO TABLE raw_campaign_table
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (description,household_key,@last) SET campaign = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/coupon.csv' INTO TABLE raw_coupon
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (coupon_upc,product_id,@last) SET campaign = TRIM(TRAILING '\r' FROM @last);
LOAD DATA LOCAL INFILE 'dataset/coupon_redempt.csv' INTO TABLE raw_coupon_redempt
  FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES
  (household_key,day,coupon_upc,@last) SET campaign = TRIM(TRAILING '\r' FROM @last);

-- DIMENSIONS (grain: one row per product / household / campaign)
CREATE TABLE dim_product (product_id INT PRIMARY KEY, manufacturer INT, department VARCHAR(100),
  brand VARCHAR(50), commodity_desc VARCHAR(150), sub_commodity_desc VARCHAR(150), curr_size_of_product VARCHAR(50));
INSERT INTO dim_product SELECT * FROM raw_product;

CREATE TABLE dim_household (household_key INT PRIMARY KEY, has_demographics TINYINT NOT NULL,
  age_desc VARCHAR(30), marital_status_code VARCHAR(10), income_desc VARCHAR(30), homeowner_desc VARCHAR(50),
  hh_comp_desc VARCHAR(50), household_size_desc VARCHAR(20), kid_category_desc VARCHAR(30));
INSERT INTO dim_household
SELECT h.household_key, d.household_key IS NOT NULL, d.age_desc, d.marital_status_code, d.income_desc,
       d.homeowner_desc, d.hh_comp_desc, d.household_size_desc, d.kid_category_desc
FROM (SELECT household_key FROM raw_transaction_data
      UNION SELECT household_key FROM raw_campaign_table) h
LEFT JOIN raw_hh_demographic d ON d.household_key = h.household_key;

CREATE TABLE dim_campaign (campaign INT PRIMARY KEY, description VARCHAR(20) NOT NULL,
  start_day INT NOT NULL, end_day INT NOT NULL, CHECK (end_day >= start_day));
INSERT INTO dim_campaign SELECT campaign, description, start_day, end_day FROM raw_campaign_desc;

-- FACTS. Surrogate keys: we do not assume (basket_id, product_id) is unique.
CREATE TABLE fact_transactions (line_id BIGINT AUTO_INCREMENT PRIMARY KEY, household_key INT NOT NULL,
  basket_id BIGINT NOT NULL, day INT NOT NULL, week_no INT NOT NULL, product_id INT NOT NULL,
  quantity INT NOT NULL, sales_value DECIMAL(10,2) NOT NULL, store_id INT NOT NULL, trans_time INT,
  retail_disc DECIMAL(10,2), coupon_disc DECIMAL(10,2), coupon_match_disc DECIMAL(10,2),
  KEY ix_hh_day (household_key, day), KEY ix_basket (basket_id, product_id), KEY ix_week (week_no),
  FOREIGN KEY (household_key) REFERENCES dim_household(household_key),
  FOREIGN KEY (product_id) REFERENCES dim_product(product_id));
INSERT INTO fact_transactions (household_key,basket_id,day,week_no,product_id,quantity,sales_value,
  store_id,trans_time,retail_disc,coupon_disc,coupon_match_disc)
SELECT household_key,basket_id,day,week_no,product_id,quantity,sales_value,store_id,trans_time,
  retail_disc,coupon_disc,coupon_match_disc FROM raw_transaction_data;

CREATE TABLE fact_coupon_redemption (redemption_id INT AUTO_INCREMENT PRIMARY KEY, household_key INT NOT NULL,
  day INT NOT NULL, coupon_upc BIGINT NOT NULL, campaign INT NOT NULL,
  KEY ix_hh_campaign (household_key, campaign),
  FOREIGN KEY (household_key) REFERENCES dim_household(household_key),
  FOREIGN KEY (campaign) REFERENCES dim_campaign(campaign));
INSERT INTO fact_coupon_redemption (household_key,day,coupon_upc,campaign)
SELECT household_key,day,coupon_upc,campaign FROM raw_coupon_redempt;

-- BRIDGES
CREATE TABLE bridge_household_campaign (household_key INT, campaign INT,
  PRIMARY KEY (household_key, campaign),
  FOREIGN KEY (household_key) REFERENCES dim_household(household_key),
  FOREIGN KEY (campaign) REFERENCES dim_campaign(campaign));
INSERT INTO bridge_household_campaign SELECT household_key, campaign FROM raw_campaign_table;

-- DISTINCT is a cleaning decision: repeated coupon-product links would multiply joins.
CREATE TABLE bridge_coupon_product (coupon_upc BIGINT, product_id INT, campaign INT,
  PRIMARY KEY (coupon_upc, product_id, campaign),
  FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
  FOREIGN KEY (campaign) REFERENCES dim_campaign(campaign));
INSERT INTO bridge_coupon_product SELECT DISTINCT coupon_upc, product_id, campaign FROM raw_coupon;

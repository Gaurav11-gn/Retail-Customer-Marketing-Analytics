# Retail Customer & Marketing Analytics

How can a retailer improve customer retention, purchase frequency and promotion effectiveness using transaction data?

**Data:** Dunnhumby, The Complete Journey (first seven tables; not included here)
**Tools:** Python, Power BI, MySQL

## Headline figures

|Measure|Value|
|-|-|
|Households|2,500|
|Baskets|about 276,000|
|Total sales value|about 8.06 million|
|Average basket value|29.14|
|Campaign assignments|7,208|
|Coupon redemptions|2,318|
|Redeeming households|434|

Sales value is not profit.

## Dashboard

### Executive overview

![Executive overview](powerbi/screenshots/Executive%20overview.png)

### Customer intelligence

![Customer intelligence](powerbi/screenshots/Customer%20Intelligence.png)

### Marketing and coupons

![Marketing and coupons](powerbi/screenshots/Marketing%20and%20Coupons.png)

### Products and categories

![Products and categories](powerbi/screenshots/Products%20and%20Categories.png)

## Project status

|Part|State|
|-|-|
|Data validation, EDA, RFM, statistics|Python notebooks|
|Power BI dashboard|Four pages built; review in progress|
|MySQL|Database loaded and analysis run on MySQL 8.0; row counts and sales totals match|
|Findings and recommendations|Completed; see the reports folder|

## Folders

* `python/` notebooks and data preparation scripts
* `sql/` database, quality checks, analysis queries and views
* `powerbi/` Power BI project, measures and screenshots
* `reports/` requirements and written reports

## Reproduce

1. Put the seven CSV files in `dataset/`.
2. `pip install -r requirements.txt`
3. Run notebooks 01 to 04 from the `python` folder.
4. `python python/prepare_data.py`
5. Open `powerbi/retail_analytics.pbip`, set the `DataFolder` parameter to your `dataset` folder, and refresh.

## Limitations

Frequent-shopper households; relative days, not calendar dates; no product cost; demographics for a subset only; campaigns were not randomly assigned, so comparisons do not show cause.


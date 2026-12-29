# Power BI build guide
Save the report as `retail_analytics.pbix` in this folder.

## Load
Get Data > MySQL database > `retail_customer_analytics`. Import the dim_, fact_ and bridge_ tables and `v_rfm`, `v_product_repeat`.
In Power Query, merge the `segment` column of `v_rfm` into `dim_household` if you want segment slicers to filter sales.
Keep `v_rfm` loaded for the RFM measure and relate it one-to-one to `dim_household`.

## Relationships (one to many, single direction)
- dim_household -> fact_transactions, fact_coupon_redemption, bridge_household_campaign
- dim_product -> fact_transactions, bridge_coupon_product, v_product_repeat
- dim_campaign -> fact_coupon_redemption, bridge_household_campaign, bridge_coupon_product

Do not turn on bidirectional filtering: it creates ambiguous paths.

## Pages
| Page | Visual | Why management uses it |
|---|---|---|
| 1 Executive | Cards: sales, baskets, households, basket value | Size of the business |
| 1 | Line: sales by week_no | Spot changes (label partial weeks) |
| 1 | Bar: sales by department; top 10 products with share | Where sales come from |
| 2 Customers | Bar: households and sales by segment | Who to protect or win back |
| 2 | Histogram of household spend; repeat rate card | Concentration and loyalty |
| 2 | Matrix: retention by cohort (export from notebook 02) | Where households drop off |
| 2 | Bar: sales by income group, with coverage note | Profile of the covered subset only |
| 3 Marketing | Bar: redemption rate by campaign, coloured by type | Which campaigns drew a response |
| 3 | Table: assignments and redemptions; rate by segment | Who responds |
| 3 | Before/after spend (SQL E4), labelled "not causal" | Behaviour after redemption |
| 4 Products | Bar: departments; table: product ranking; brand bar | Range decisions |
| 4 | Table: repeat rate (100+ households); basket pairs (SQL F3) | Loyalty drivers and offers to test |

Slicers: week range, department, segment, campaign type. Keep 4 to 6 visuals per page.

## Check before publishing
Total sales, baskets and households must match SQL query A1 with no filters.

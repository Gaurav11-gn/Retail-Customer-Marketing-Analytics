# Business Requirements: Retail Customer & Marketing Analytics

**Status:** v0.1, taken as approved to start building
**Prepared by:** Junior Data Analyst
**Note:** The company and stakeholders are a portfolio scenario. The data is the Dunnhumby *The Complete Journey* dataset.

## 1. Company background

A grocery retailer runs physical stores and tracks household purchases, mainly through loyalty-card style identification. It sends marketing campaigns containing coupons to selected households.

Published descriptions of the dataset say it covers about two years of purchases by about 2,500 frequent-shopper households. We will verify this against the files.

## 2. Business problem

Management spends money on discounts and campaigns but cannot clearly answer:

- Which households generate the most sales, and are any of them reducing their shopping?
- Which households respond to campaigns and coupons?
- Which departments, brands and products bring households back?
- Where should the next marketing effort be directed, and how should its effect be tested?

**Central question:** How can the retailer improve customer retention, purchasing frequency and promotional effectiveness using transaction data?

This analysis can identify opportunities and propose tests. It cannot by itself prove that an action will improve a KPI.

## 3. Why management needs this

- Losing a regular household loses its future shopping trips.
- Coupons given to households that would have bought anyway reduce margin for little gain.
- Marketing budget is limited, so households must be prioritised.

## 4. Stakeholders

| Stakeholder | Decision they make | What they need |
|---|---|---|
| Head of Marketing (sponsor) | Campaign budget | Campaign reach and redemption |
| CRM / Loyalty Manager | Whom to retain or reactivate | Segments and at-risk list |
| Category Managers | Range and promotions | Department, brand and product performance |
| Store Operations | Store-level actions | Sales and basket patterns |
| Finance | Approves discount spend | Sales and discount values, clear limits on profit claims |
| BI Lead (your reviewer) | Signs off quality | Reproducible, reconciled numbers |

## 5. Objectives

| ID | Investigation | Measurable objective | Done when |
|---|---|---|---|
| A | Sales performance | Explain how sales value varies by week and department, and how concentrated it is by product | Trend and contribution figures reconcile to total sales value |
| B | Customer behaviour | Measure spend, trips and basket value for every purchasing household | One row per household; totals reconcile with A |
| C | RFM segmentation | Assign every purchasing household to exactly one segment | Segment counts sum to household count; rules documented |
| D | Retention | Measure how many households stay active in successive 4-week periods | Retention table by cohort and by segment |
| E | Campaigns and coupons | Compare household redemption rate across campaigns | Every rate has a stated numerator and denominator |
| F | Products | Identify repeat-purchase products and products often bought together | Ranked lists with minimum-volume thresholds |

## 6. Key business questions

1. What share of sales value comes from the top 20% of households?
2. Is change in weekly sales driven by active households, trips per household or basket value?
3. Which previously frequent households have slowed or stopped shopping?
4. How does household redemption rate differ by campaign and campaign type?
5. How does redeemers' spending compare with non-redeemers', before and after redemption?
6. Which departments and products are associated with frequent repeat purchase?
7. Which households should be targeted first, and what experiment would test the action?

## 7. KPI definitions (provisional until data is validated)

| KPI | Definition |
|---|---|
| Total sales value | Sum of SALES_VALUE. Not profit, and not necessarily what the customer paid |
| Total baskets | Count of distinct BASKET_ID |
| Active households | Distinct HOUSEHOLD_KEY with a purchase in the period |
| Average basket value | Total sales value / total baskets |
| Trip frequency | Baskets / active households, per 4-week period |
| Repeat-purchase rate | Households with a basket on 2 or more distinct days / purchasing households, within a stated window |
| Period retention | Households in a cohort active in period N / households in that cohort |
| Sales contribution | Sales value of a group / total sales value |
| Household redemption rate | Assigned households redeeming at least one coupon from that campaign / households assigned to it |
| Product repeat rate | Households buying a product on 2 or more distinct days / households buying it |

No targets are set yet. Baselines must be measured first.

## 8. Scope

**In scope:** the first seven tables; analysis of sales, households, segments, retention, campaigns, coupons and products; a four-page Power BI dashboard.

**Out of scope for now:** causal_data, forecasting, predictive models, profit and ROI, store layout, online behaviour.

## 9. Limitations and risks

| Limitation | Consequence |
|---|---|
| Households are frequent shoppers, not a random sample | Retention will probably look better than for all customers |
| DAY is a relative index | No month names, holidays or true seasonality |
| First observed purchase is not acquisition | Cohorts mean "first seen", not "new customer" |
| Demographics cover only some households | Demographic findings apply to that subset only |
| No product cost | No margin, profit or ROI |
| TypeA campaigns: each household got 16 coupons from a larger pool, and which 16 is not recorded | Coupon-level redemption rates cannot be calculated for TypeA |
| Campaigns were not randomly assigned | Comparisons show association, not campaign effect |
| Heavy shoppers have more chances to redeem | Redeemer spend gaps may reflect existing habits |
| Campaigns may overlap | A purchase cannot safely be credited to one campaign |

## 10. Expected outcomes

- A documented, prioritised set of household segments.
- A view of which campaigns drew redemptions, and from whom.
- Product and department priorities.
- Recommendations, each with a KPI and a proposed test (such as a holdout group).

## 11. Approval

| Reviewer | Decision | Date | Comments |
|---|---|---|---|
| | | | |

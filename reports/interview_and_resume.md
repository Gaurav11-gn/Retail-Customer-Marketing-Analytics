# Interview preparation and resume text

## Resume (use only once you have run and understood the work)
Retail Customer & Marketing Analytics (personal project; MySQL, Python, Power BI)
- Designed a MySQL model for household grocery transactions, campaigns and coupons, with data-quality checks.
- Built RFM segmentation, 4-week cohort retention and household redemption-rate analysis.
- Tested hypotheses at household level with effect sizes and documented the limits of observational data.
Mention Power BI only after you build the dashboard. Add result figures only from your own run.

## Questions and answers
1. **What is the grain of fact_transactions?** One row per source transaction line. I did not assume basket and product are unique.
2. **Why is SALES_VALUE not profit?** There is no product cost, and discounts affect what the shopper paid.
3. **Redemption rate vs conversion rate?** Mine is assigned households that redeemed / assigned households. Conversion needs a defined target action.
4. **Why not say coupons raised spend?** Assignment was not random, and heavy shoppers have more chances to redeem.
5. **How did you avoid circular segment testing?** Segments came from earlier days; spend was measured later.
6. **Why Mann-Whitney as well as Welch?** Spend is usually skewed. They answer different questions: distribution ranks vs means.
7. **Why LEFT JOIN for redemption rate?** An inner join drops non-redeemers and campaigns with no redemptions.
8. **RANK vs DENSE_RANK vs ROW_NUMBER?** Gaps after ties; no gaps; unique number even for ties.
9. **What is the biggest limitation?** A frequent-shopper panel, so results may not represent all customers.
10. **How would you prove a retention action works?** Randomly hold out part of the target group and compare retention.

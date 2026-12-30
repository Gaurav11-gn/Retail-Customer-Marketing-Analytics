# Statistical findings

One row per household. All results are associations from observational data. P-values in the summary are Holm-adjusted for four tests.

| Test | n | Statistic | Adjusted p | Effect size | Business meaning |
|---|---|---|---|---|---|
| Redeemers vs non-redeemers (spend) | 434 / 1,150 | Mann-Whitney U = 380,676 | < 0.001 | rank-biserial 0.53; Cohen's d 0.92 | Redeemers spend much more, but see bias check |
| Earlier segment vs later spend | 2,498 | Kruskal-Wallis H = 1,219 | < 0.001 | epsilon squared 0.49 | Segments help predict later spend |
| Income group and spend | 801 | F = 5.42 | < 0.001 | R squared 0.08 | Related, but income explains little |
| Income group and redemption | 760 | Chi-square = 24.7, 11 df | 0.010 | Cramer's V 0.18 | Weak association |

## Details
- **Test 1:** mean difference 2,925 (95% CI 2,513 to 3,336). Before the first campaign the gap already existed: medians 1,175 and 665, mean difference 569 (95% CI 459 to 680). Coupons cannot be credited with the whole difference.
- **Test 2:** median spend in the later 168 days ranged from 126 (Hibernating) to 1,641 (Champions). Pairwise follow-up tests were not run.
- **Test 3:** linear regression on log spend with robust errors. Some income groups are very small (5 to 11 households).
- **Test 4:** 17% of expected counts were below 5.
- **Coverage:** tests 3 and 4 use only households with demographic data.

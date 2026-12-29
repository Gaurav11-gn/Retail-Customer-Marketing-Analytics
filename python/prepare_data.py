"""Copy into the project's python folder, then run:  python python/prepare_data.py
Writes reports/retention.csv and reports/basket_pairs.csv for Power BI."""
from pathlib import Path
import numpy as np, pandas as pd
from scipy import sparse

ROOT = Path(__file__).resolve().parents[1]
def load(n):
    d = pd.read_csv(ROOT / "dataset" / f"{n}.csv"); d.columns = d.columns.str.strip().str.lower(); return d
tx, product = load("transaction_data"), load("product")

# Retention: 28-day periods, incomplete last period excluded. Cohort = first period seen.
a = tx.loc[tx.day <= tx.day.max() // 28 * 28, ["household_key", "day"]].copy()
a["period"] = (a.day - 1) // 28 + 1
a = a[["household_key", "period"]].drop_duplicates()
a["cohort"] = a.groupby("household_key").period.transform("min")
a["periods_since_first"] = a.period - a.cohort
a.to_csv(ROOT / "reports" / "retention.csv", index=False)

# Product categories bought together. lift above 1 = more often than chance.
p = tx[["basket_id", "product_id"]].merge(product[["product_id", "commodity_desc"]], on="product_id")
p = p.loc[p.commodity_desc.fillna("").str.strip() != "", ["basket_id", "commodity_desc"]].drop_duplicates()
bi, _ = pd.factorize(p.basket_id); ci, names = pd.factorize(p.commodity_desc)
X = sparse.csr_matrix((np.ones(len(p), dtype=np.int32), (bi, ci)))
co = sparse.triu(X.T @ X, k=1).tocoo(); n = np.asarray(X.sum(axis=0)).ravel()
out = pd.DataFrame({"item_a": names[co.row], "item_b": names[co.col], "baskets_together": co.data,
                    "lift": (co.data * X.shape[0] / (n[co.row] * n[co.col])).round(3)})
out[out.baskets_together >= 500].nlargest(20, "lift").to_csv(ROOT / "reports" / "basket_pairs.csv", index=False)
print("Saved retention.csv and basket_pairs.csv in", ROOT / "reports")

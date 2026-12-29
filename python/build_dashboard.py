"""Builds reports/dashboard.html (4 pages) from the CSVs in dataset/.
Run from anywhere:  python python/build_dashboard.py
"""
from pathlib import Path
import numpy as np, pandas as pd, plotly.express as px
from plotly.offline import get_plotlyjs
from scipy import sparse

ROOT = Path(__file__).resolve().parents[1]

def load(name):
    df = pd.read_csv(ROOT / "dataset" / f"{name}.csv")
    df.columns = df.columns.str.strip().str.lower()
    return df

tx, product, demo = load("transaction_data"), load("product"), load("hh_demographic")
camp, assign, coupon, red = load("campaign_desc"), load("campaign_table"), load("coupon"), load("coupon_redempt")

def rfm_table(tx):
    """Same rules as SQL view v_rfm and notebook 03."""
    g = tx.groupby("household_key")
    r = pd.DataFrame({"recency": tx.day.max() - g.day.max(), "frequency": g.basket_id.nunique(), "monetary": g.sales_value.sum().round(2)})
    score = lambda s, asc=True: np.ceil((5 * s.rank(method="max", pct=True, ascending=asc)).round(9)).astype(int)
    R, F, M = score(r.recency, False), score(r.frequency), score(r.monetary)
    r["segment"] = np.select([(R>=4)&(F>=4)&(M>=4), (R>=3)&(F>=4), (R>=3)&((F==3)|(M>=3)), R>=3, (F>=3)|(M>=3)],
        ["Champions", "Loyal Customers", "Potential Loyalists", "New or Low-Frequency", "At-Risk"], default="Hibernating")
    return r

def chart(fig, title, note):
    fig.update_layout(title=title, template="plotly_white", height=380, margin=dict(l=10, r=10, t=50, b=10))
    return f'<div class="card">{fig.to_html(full_html=False, include_plotlyjs=False, config={"responsive": True})}<p>{note}</p></div>'

def table(df, title, note):
    body = df.to_html(index=False, border=0, float_format=lambda v: f"{v:,.3f}") if len(df) else "<p>No rows meet the minimum volume.</p>"
    return f'<div class="card"><h3>{title}</h3><div class="scroll">{body}</div><p>{note}</p></div>'

def kpis(items):
    return '<div class="kpis">' + "".join(f'<div class="kpi"><span>{k}</span><b>{v}</b></div>' for k, v in items) + "</div>"

def barh(s, title, note, label):
    s = s.sort_values()
    f = px.bar(x=s.values, y=s.index.astype(str), orientation="h", labels={"x": label, "y": ""})
    return chart(f, title, note)

pages = {}
total = tx.sales_value.sum(); baskets = tx.basket_id.nunique(); hh = tx.household_key.nunique()
p = tx.merge(product[["product_id", "department", "brand", "commodity_desc"]], on="product_id", how="left")

# Page 1
w = tx.groupby("week_no").agg(sales=("sales_value", "sum"), days=("day", "nunique")).reset_index()
dep = p.groupby("department").sales_value.sum()
prod = p.groupby(["product_id", "department", "commodity_desc"]).agg(sales=("sales_value", "sum"), households=("household_key", "nunique")).reset_index()
top = prod.nlargest(10, "sales").assign(share_pct=lambda d: 100 * d.sales / total)
pages["Executive overview"] = kpis([("Total sales value", f"{total:,.0f}"), ("Baskets", f"{baskets:,}"), ("Households", f"{hh:,}"), ("Average basket value", f"{total/baskets:,.2f}")]) + \
    chart(px.line(w, x="week_no", y="sales", hover_data=["days"], labels={"week_no": "Week (relative)", "sales": "Sales value"}), "Weekly sales", "Check days observed before reading the first or last weeks.") + \
    barh(dep.nlargest(10), "Top 10 departments", "Where sales come from.", "Sales value") + \
    table(top, "Top 10 products and their share of sales", "Sales value is not profit.")

# Page 2
rfm = rfm_table(tx)
seg = rfm.groupby("segment").agg(households=("monetary", "size"), sales=("monetary", "sum"))
share = (100 * seg / seg.sum()).reset_index().melt("segment", var_name="measure", value_name="percent")
days = tx.groupby("household_key").day.nunique()
spend = rfm.monetary.sort_values(ascending=False)
a = tx.loc[tx.day <= tx.day.max() // 28 * 28, ["household_key", "day"]].copy()
a["period"] = (a.day - 1) // 28 + 1
a = a[["household_key", "period"]].drop_duplicates()
a["cohort"] = a.groupby("household_key").period.transform("min"); a["age"] = a.period - a.cohort
m = a.pivot_table(index="cohort", columns="age", values="household_key", aggfunc="nunique")
ret = m.div(m[0], axis=0)
d = demo.merge(rfm.monetary.reset_index(), on="household_key")
inc = d.groupby("income_desc").monetary.agg(households="size", median_spend="median").reset_index()
pages["Customer intelligence"] = kpis([("Repeat purchase rate", f"{(days >= 2).mean():.1%}"), ("Sales share, top 20% households", f"{spend.head(int(np.ceil(.2*len(spend)))).sum()/total:.1%}")]) + \
    chart(px.bar(share, x="percent", y="segment", color="measure", barmode="group", orientation="h"), "RFM segments: share of households and of sales", "Who to protect or win back.") + \
    chart(px.histogram(rfm, x="monetary", nbins=50, labels={"monetary": "Sales value per household"}), "Household spend distribution", "Shows how uneven spending is.") + \
    chart(px.imshow(ret, color_continuous_scale="Blues", zmin=0, zmax=1, aspect="auto", labels={"x": "Periods since first seen", "y": "First-seen period", "color": "Share active"}), "Retention by 4-week cohort", "First seen is not acquisition. Small cohorts are noisy.") + \
    table(inc, "Spend by income group", f"Covers only {len(d):,} of {hh:,} households.")

# Page 3
asg = assign[["household_key", "campaign"]].drop_duplicates()
done = red[["household_key", "campaign"]].drop_duplicates().assign(redeemed=1)
x = asg.merge(done, how="left").fillna({"redeemed": 0})
c = x.groupby("campaign").redeemed.agg(assigned="size", redeemers="sum").reset_index().merge(camp[["campaign", "description"]])
c["rate"] = c.redeemers / c.assigned
c["campaign"] = c.campaign.astype(str)
people = pd.DataFrame(index=asg.household_key.unique())
people["segment"] = rfm.segment.reindex(people.index); people["redeemed"] = people.index.isin(red.household_key)
bys = people.groupby("segment").redeemed.mean()
use = red.groupby("household_key").size()
first = red.groupby("household_key").day.min()
first = first[(first > 56) & (first + 56 <= tx.day.max())].rename("first")
j = tx.merge(first, left_on="household_key", right_index=True)
rel = j.day - j["first"]
before = j.sales_value.where(rel.between(-56, -1), 0).sum() / max(len(first), 1)
after = j.sales_value.where(rel.between(1, 56), 0).sum() / max(len(first), 1)
pages["Marketing and coupons"] = kpis([("Campaign assignments", f"{len(asg):,}"), ("Coupon redemptions", f"{len(red):,}"), ("Redeeming households", f"{red.household_key.nunique():,}")]) + \
    chart(px.bar(c, x="campaign", y="rate", color="description", hover_data=["assigned", "redeemers"], labels={"rate": "Household redemption rate"}).update_yaxes(tickformat=".0%").update_xaxes(type="category"), "Redemption rate by campaign", "Assigned households that redeemed. Not a conversion rate.") + \
    chart(px.bar(c, x="campaign", y=["assigned", "redeemers"], barmode="group", labels={"value": "Households"}), "Assigned and redeeming households", "Campaign reach and response.") + \
    barh(bys * 100, "Assigned households that ever redeemed, by segment", "Segments use the whole period, so this is descriptive only.", "Percent") + \
    chart(px.histogram(x=use.values, labels={"x": "Redemptions per redeeming household"}), "Coupon usage", "Whether use is concentrated in a few households.") + \
    chart(px.bar(x=["56 days before", "56 days after"], y=[before, after], labels={"x": "", "y": "Average sales per household"}), f"Spend around first redemption ({len(first):,} households)", "Not causal: timing and other campaigns can explain a change.")

# Page 4
brand = p.groupby("brand").sales_value.sum()
q = p[p.quantity > 0].groupby(["product_id", "household_key"]).day.nunique()
rep = q.groupby("product_id").agg(buying_households="size", repeat_rate=lambda s: (s >= 2).mean())
rep = rep[rep.buying_households >= 100].nlargest(20, "repeat_rate").reset_index().merge(product[["product_id", "commodity_desc"]])
items = p.loc[p.commodity_desc.fillna("").str.strip() != "", ["basket_id", "commodity_desc"]].drop_duplicates()
bi, _ = pd.factorize(items.basket_id); ci, names = pd.factorize(items.commodity_desc)
X = sparse.csr_matrix((np.ones(len(items), dtype=np.int32), (bi, ci)))
co = sparse.triu(X.T @ X, k=1).tocoo(); n = np.asarray(X.sum(axis=0)).ravel()
pairs = pd.DataFrame({"item_a": names[co.row], "item_b": names[co.col], "baskets_together": co.data,
                      "lift": co.data * X.shape[0] / (n[co.row] * n[co.col])})
pairs = pairs[pairs.baskets_together >= 500].nlargest(20, "lift")
pages["Products and categories"] = barh(dep.nlargest(10), "Department sales", "Range priorities.", "Sales value") + \
    barh(brand, "Sales by brand type", "No margin data, so this is sales only.", "Sales value") + \
    table(prod.nlargest(25, "sales"), "Product ranking", "Top 25 by sales value.") + \
    table(rep, "Product repeat-purchase rate", "Products bought by 100 or more households.") + \
    table(pairs, "Bought together", "Lift above 1 means more often than chance. At least 500 shared baskets.")

nav = "".join(f'<button onclick="show({i})">{t}</button>' for i, t in enumerate(pages))
body = "".join(f'<section><h2>{t}</h2><div class="grid">{h}</div></section>' for t, h in pages.items())
css = """body{font-family:system-ui,sans-serif;margin:0;padding:16px;background:#f4f6f8;color:#1b2733}
button{padding:8px 14px;margin:0 6px 6px 0;border:1px solid #b8c4cf;background:#fff;border-radius:6px;cursor:pointer}
button.on{background:#1f4e79;color:#fff}.grid{display:grid;grid-template-columns:repeat(auto-fit,minmax(min(100%,460px),1fr));gap:14px}
.card{background:#fff;border-radius:8px;padding:12px;min-width:0}.scroll{overflow:auto;max-height:360px}
td,th{padding:4px 8px;text-align:right;font-size:13px}.kpis{grid-column:1/-1;display:flex;gap:14px;flex-wrap:wrap}
.kpi{background:#fff;border-radius:8px;padding:12px 18px;flex:1;min-width:160px}.kpi span{display:block;font-size:13px}.kpi b{font-size:24px}"""
js = """function show(i){document.querySelectorAll('section').forEach((s,k)=>s.style.display=k==i?'block':'none');
document.querySelectorAll('button').forEach((b,k)=>b.classList.toggle('on',k==i));window.dispatchEvent(new Event('resize'))}show(0)"""
out = ROOT / "reports" / "dashboard.html"
out.write_text(f'<!doctype html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Retail Analytics Dashboard</title><style>{css}</style><script>{get_plotlyjs()}</script></head><body><h1>Retail Customer &amp; Marketing Analytics</h1><nav>{nav}</nav>{body}<script>{js}</script></body></html>', encoding="utf-8")
print("Saved", out)

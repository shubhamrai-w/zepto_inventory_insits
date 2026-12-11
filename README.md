# Zepto Commercial Intelligence Studio — SQL, PostgreSQL & Power BI

An end-to-end **Business Intelligence & Commercial Analytics** case study evaluating inventory availability, dark-store shelf efficiency, pricing structure, and discount leakage across a Zepto product catalog snapshot — built for **Business Analyst, Data Analyst, and BI Analyst** roles.

![Zepto Executive Dashboard in Power BI Desktop](powerbi/screenshots/executive_overview.png)

---

## Business Problem & Objectives

Quick-commerce dark stores operate inside a constrained 1,500–3,000 sq. ft. footprint with 10-to-15-minute fulfillment SLAs. Every shelf slot carries an opportunity cost, and poorly monitored stockouts or unfocused discounts directly erode contribution margin.

**Core objectives:**
1. Audit and clean raw catalog data to eliminate cross-category duplicates and pricing/weight anomalies.
2. Quantify stockout hotspots and identify high-MRP replenishment priorities.
3. Measure dark-store shelf efficiency (`₹ / kg`) and Pareto/ABC value concentration.
4. Pinpoint discount leakage across MRP × Discount quadrants and discount bands.
5. Deliver a **native 5-page Microsoft Power BI dashboard**, **executive memo**, and **data-backed recommendations** without fabricating unsupported KPIs.

---

## Tools & Technologies

- **Database & SQL:** PostgreSQL 14+ (CTEs, window functions, `ROW_NUMBER()`, `RANK()`, `DENSE_RANK()`, `FILTER`)
- **BI & Visualization:** Microsoft Power BI Desktop (`.pbip`), Star Schema modeling, Power Query (M), DAX (26 measures), Custom Dark Navy / Zepto Purple & Yellow theme
- **Reporting & Web Preview:** Executive Strategy Memo (Markdown) + interactive browser dashboard ([GitHub Pages](https://shubhamrai-w.github.io/Zepto-Commercial-Intelligence-Studio/))
- **Version Control:** Git & GitHub

---

## Dataset Description & Explicit Limitations

- **Source:** `data/zepto_v2.csv` (`3,732` raw rows → **`1,800` unique deduplicated SKUs** across `9` canonical categories)
- **Critical Data Quality Catch:** **1,931 rows (51.76%)** were exact SKU duplicates mirrored across mislabeled categories (e.g., *Munchies* = *Cooking Essentials*, *Paan Corner* = *Personal Care*, *Ice Cream & Desserts* = *Packaged Food* = *Chocolates & Candies*, *Dairy* = *Beverages*). Deduplicating prevents a **+111.92%** naive double-counting inflation (`₹22.43L` → **`₹10.58L`**). Also removed **1 zero-MRP anomaly**, trimmed **296 untrimmed names**, and flagged **4 raw rows (2 unique)** with `weightInGms = 0`.
- **Snapshot Boundaries (No Fabricated KPIs):** The dataset contains **no order-level IDs, no timestamps, and no COGS/vendor margin columns**. Therefore, **Total Orders**, **AOV**, **time-series trends**, and **net profitability** are intentionally **omitted** rather than fabricated. Revenue metrics strictly measure **potential inventory value** (`availableQuantity × sellingPrice`).

---

## Key Headline Findings (Verified on 1,800 Unique SKUs)

| Metric | Value | Business Takeaway |
| :--- | :--- | :--- |
| **Raw → Unique SKUs** | `3,732 → 1,800` | Eliminated 1 zero-MRP row & **1,931 cross-category duplicates (51.76%)** |
| **Potential Inventory Value** | **₹10,58,453.60** | Prevents **+111.9%** naive double-counting inflation (`₹22.43L` raw) |
| **Stock Availability / OOS Rate** | **87.94% / 12.06%** | `217` OOS SKUs; hotspots: *Biscuits* (**28.57%**), *Dairy & Bread* (**23.89%**), *Meats & Eggs* (**21.88%**) |
| **Discount Concentration** | **57.3% spend in Q1** | Just **200 High-MRP/High-Disc SKUs (11.1%)** absorb `₹66,214` of the `₹1,15,512` discount pool |
| **Top Shelf Efficiency** | **₹778.91 / kg** | *Personal Care* leads; *Cooking Essentials* holds `48.2%` of weight at `₹240.18 / kg` |
| **Pareto / ABC Concentration** | **33.5% SKUs = 70% Value** | `531` Tier-A in-stock SKUs generate `₹7,40,536` of potential catalog value |

---

## Native 5-Page Power BI Dashboard

Open [powerbi/Zepto_Executive_Dashboard.pbip](powerbi/Zepto_Executive_Dashboard.pbip) directly in **Microsoft Power BI Desktop** and click **Refresh** on the Home ribbon.

| Page | Focus & Key Visuals |
| :--- | :--- |
| **1. Executive Overview** | Potential Value (`₹10.58L`), Unique Products (`1,800`), Avg Selling Price, Avg Discount %, Stock Availability %, OOS Rate %, Category Revenue, Shelf Efficiency (`₹/kg`), ABC Donut, OOS Hotspots *(with snapshot limitation note)* |
| **2. Product & Category** | Category count (`9`), Tier A SKUs (`531` = `70%`), Product Count & ASP by category, Category Scorecard table (Revenue, Share %, ASP), SKU Revenue Leaderboard |
| **3. Pricing & Discounts** | Total Discount Pool (`₹1,15,512`), Q1 Margin-Risk Spend (`₹66,214` / `57.3%`), Avg MRP, 2×2 Quadrant chart, Revenue by Discount Range, Quadrant Action Matrix, Highest-Discounted SKUs table |
| **4. Inventory & Stock** | In-Stock (`1,583`) vs. OOS (`217`), Availability %, High-MRP OOS (`>₹300`), Shelf Weight (`kg`), Category Availability %, Weight Tier profile, Naive vs. Deduplicated Audit chart, Restocking Detail table |
| **5. Insights & Actions** | Headline reconciliation KPIs, High-Revenue vs. Stockout Risk charts, and **5 Actionable Business Recommendations (`P0–P3`)** backed by `dim_recommendations.csv` |

### Verified Power BI Desktop Screenshots

![Pricing & Discount Leakage Page in Power BI Desktop](powerbi/screenshots/pricing_discount_leakage.png)

*(See [powerbi/README.md](powerbi/README.md) for the complete star-schema diagram, DAX documentation, Power Query M steps, and setup instructions.)*

---

## Project Architecture & Repository Structure

```text
data/zepto_v2.csv
    │
    ├──► sql/ (PostgreSQL Pipeline)
    │      ├── 01_schema_and_load.sql            # Staging schema & CSV load
    │      ├── 02_data_cleaning_and_audit.sql    # Audit, paise→INR, deduplication
    │      └── 03_business_analysis.sql          # CTE & window-function KPIs
    │
    ├──► powerbi/ (Native 5-Page Power BI Desktop Project)
    │      ├── Zepto_Executive_Dashboard.pbip    # Open in Power BI Desktop
    │      ├── Zepto_Executive_Dashboard.SemanticModel/  # 7 tables, 3 relationships, 26 DAX measures
    │      ├── Zepto_Executive_Dashboard.Report/ # 5-page layout + Dark Navy Zepto theme
    │      ├── data/                             # Pre-cleaned star-schema CSVs
    │      ├── screenshots/                      # Verified Power BI Desktop captures
    │      ├── measures.dax                      # Full DAX measures library
    │      ├── transform_zepto.pq                # Power Query (M) ETL script
    │      ├── zepto_theme.json                  # Dark Navy + Zepto Purple/Yellow theme
    │      └── README.md                         # Setup & data model guide
    │
    ├──► reports/executive_summary.md            # 1-page leadership memo
    └──► dashboard/zepto_dashboard.html          # Offline interactive HTML dashboard
```

---

## 5 Actionable Business Recommendations (Impact × Effort)

1. **P0 — Stockout Recovery:** Automated reorder triggers for Tier-A staples & high-MRP OOS items (*Patanjali Ghee ₹565, MamyPoko XL ₹399, Aashirvaad Atta ₹315*) and high-OOS categories (*Biscuits 28.57%, Dairy 23.89%*).
2. **P1 — Discount Optimization:** Audit the `200` Q1 SKUs absorbing `57.3%` of discount spend; shift flat markdowns to conditional cart-threshold or bundle promos.
3. **P2 — Dark-Store Shelf Allocation:** Prioritize fast-pick bins for high-`₹/kg` categories (*Personal Care, Health & Hygiene, Packaged Food*); move `≥5 kg` Bulk SKUs to back-bay storage.
4. **P2 — Pareto / ABC Control:** Enforce daily cycle counts on `531` Tier-A SKUs (`70%` value) and rationalize slow-moving Tier-C long-tail SKUs (`624` SKUs = `10%` value).
5. **P3 — Catalog Data Hygiene:** Enforce upstream SKU deduplication keys, non-zero weight/MRP checks, and add `fact_orders`, `dim_dark_store`, and `sku_cogs` for Phase 2 profit/AOV analytics.

---

## How to Run

1. **PostgreSQL:** Execute `sql/01_schema_and_load.sql`, `02_data_cleaning_and_audit.sql`, and `03_business_analysis.sql` in order.
2. **Power BI Desktop:** Open [powerbi/Zepto_Executive_Dashboard.pbip](powerbi/Zepto_Executive_Dashboard.pbip) → click **Refresh** on the **Home** ribbon.
3. **Live Browser View (No Download):** Open https://shubhamrai-w.github.io/Zepto-Commercial-Intelligence-Studio/
4. **Executive Memo:** Read [reports/executive_summary.md](reports/executive_summary.md) for the full findings and Phase 2 data requests.

---

## Skills Demonstrated

`PostgreSQL` · `Advanced SQL (CTEs, Window Functions)` · `Data Quality Auditing` · `Power BI Desktop (.pbip)` · `Star Schema Modeling` · `Power Query (M)` · `DAX` · `Executive Storytelling` · `Quick-Commerce Unit Economics`

---

## Resume-Ready Bullet Points (Verified)

> **Zepto Commercial Intelligence Studio | PostgreSQL, SQL, Power BI, DAX, Power Query**
> - Audited and cleaned **3,732 raw catalog rows**, removing **1,931 cross-category duplicate SKUs (51.8%)** and text/pricing anomalies to prevent a **+111.9% double-counting inflation** in potential inventory value (`₹22.43L → ₹10.58L` across **1,800 unique SKUs**).
> - Engineered modular PostgreSQL analytics (**CTEs, window functions**) and a **5-page native Power BI star-schema dashboard** (**7 tables, 3 relationships, 26 DAX measures**) uncovering that **11.1% of SKUs absorb 57.3% of discount spend** and flagging **28.6% stockouts** in *Biscuits*.
> - Delivered a **1-page executive strategy memo** and **5 data-backed Impact × Effort recommendations**, explicitly documenting snapshot boundaries (omitting unsupported Orders/AOV/COGS metrics instead of fabricating KPIs).

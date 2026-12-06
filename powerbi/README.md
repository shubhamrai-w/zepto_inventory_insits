# Power BI Executive Dashboard Package

![Zepto Executive Dashboard in Power BI Desktop](screenshots/executive_overview.png)

![Pricing & Discount Leakage Page in Power BI Desktop](screenshots/pricing_discount_leakage.png)

Everything needed to open and customize the **native 5-page Power BI Desktop** dashboard ([Zepto_Executive_Dashboard.pbip](Zepto_Executive_Dashboard.pbip)) for the **Zepto Commercial Intelligence Studio** case study — using a clean star schema that reconciles 100% with the PostgreSQL pipeline (`sql/02_data_cleaning_and_audit.sql` and `sql/03_business_analysis.sql`).

> **Snapshot Data Boundaries (No Fabricated KPIs):** The source dataset (`data/zepto_v2.csv`) is a static catalog snapshot without order-level IDs, timestamps, or COGS/margin data. Therefore, **Total Orders**, **AOV**, **time-series revenue trends**, and **net profitability** are intentionally omitted rather than fabricated. Revenue metrics strictly measure **potential inventory value** (`availableQuantity × sellingPrice`).

---

## Package Contents

| File | Purpose |
| :--- | :--- |
| [Zepto_Executive_Dashboard.pbip](Zepto_Executive_Dashboard.pbip) | Native **5-page Power BI Desktop Project** (open directly in Power BI Desktop & click Refresh) |
| [data/fact_inventory.csv](data/fact_inventory.csv) | 1,800 deduplicated SKUs with INR pricing, weight tiers, pricing quadrants, discount ranges & ABC tiers |
| [data/dim_category.csv](data/dim_category.csv) | Category dimension table (9 canonical categories) with shelf efficiency (`₹/kg`) rank |
| [data/dim_pricing_segment.csv](data/dim_pricing_segment.csv) | 2×2 MRP vs. Discount quadrant dimension with sort order & recommended actions |
| [data/dim_discount_range.csv](data/dim_discount_range.csv) | Ordered discount bands (`0%`, `1-5%`, `6-10%`, `11-15%`, `16-20%`, `>20%`) |
| [data/dim_recommendations.csv](data/dim_recommendations.csv) | 5 prioritized, data-backed business recommendations (`P0–P3`) |
| [data/fact_data_audit.csv](data/fact_data_audit.csv) | Pre- vs. post-deduplication reconciliation (`3,731 → 1,800` SKUs, `₹22.43L → ₹10.58L`) |
| [transform_zepto.pq](transform_zepto.pq) | Power Query (M) ETL script reproducing the exact SQL cleaning & deduplication |
| [measures.dax](measures.dax) | Complete DAX measures library (**26 measures** in `model.bim`) |
| [zepto_theme.json](zepto_theme.json) | Custom Zepto executive theme (plum `#5B21B6`, teal `#0D9488`, rose `#E11D48`, amber `#D97706`) |

---

## 5-Page Native Power BI Report Structure

1. **Executive Overview** — Potential Inventory Value (`₹10.58L`), Unique Products (`1,800`), Avg Selling Price, Avg Discount % (`7.72%`), Stock Availability % (`87.94%`), OOS Rate % (`12.06%`), Category Revenue, Shelf Efficiency (`₹/kg`), ABC Donut, and OOS Hotspots (with explicit snapshot limitation note).
2. **Product & Category** — Category count (`9`), Tier A SKUs (`531` = `70%` value), Product Count & ASP by category, Category Scorecard table (Revenue, Contribution %, ASP), and SKU Revenue Leaderboard.
3. **Pricing & Discounts** — Total Discount Pool (`₹1,15,512`), Q1 Margin-Risk Spend (`₹66,214` / `57.3%`), Avg MRP, 2×2 Quadrant bar chart, Potential Revenue by Discount Range, Quadrant Action Matrix, and Highest-Discounted SKUs table.
4. **Inventory & Stock** — In-Stock (`1,583`) vs. Out-of-Stock (`217`), Stock Availability % (`87.94%`), High-MRP OOS (`>₹300`), Shelf Weight (`kg`), Category Availability %, Weight Tier distribution, Data Audit (`₹22.43L` naive vs. `₹10.58L` deduplicated), and Restocking Detail table.
5. **Insights & Actions** — Headline reconciliation KPIs, High-Revenue vs. Stockout Risk summary visuals, and the **5 Actionable Business Recommendations** table (`dim_recommendations`).

---

## 1. Load Data & Star Schema Model

1. Open **Power BI Desktop** → **Get Data → Text/CSV** and load all four files in `powerbi/data/`:
   - `fact_inventory.csv`
   - `dim_category.csv`
   - `dim_pricing_segment.csv`
   - `fact_data_audit.csv`
   *(Alternatively, use [transform_zepto.pq](transform_zepto.pq) to ingest directly from `../data/zepto_v2.csv`.)*
2. In **Model view**, create these relationships (One-to-Many, single cross-filter direction):
   - `dim_category[category]` `1 ── *` `fact_inventory[category]`
   - `dim_pricing_segment[pricing_segment]` `1 ── *` `fact_inventory[pricing_segment]`
   - Keep `fact_data_audit` standalone (used only on Page 3 & audit callouts).
3. In **Data view**, set **Sort by Column**:
   - `dim_pricing_segment[pricing_segment]` → sort by `sort_order`
   - `fact_inventory[weight_tier]` → sort by `weight_tier_sort`
   - `fact_inventory[abc_tier]` → sort by `abc_tier_sort`
4. Apply the theme: **View → Themes → Browse for themes →** select [zepto_theme.json](zepto_theme.json).
5. Create a blank table named `_Measures` (**Home → Enter Data**) and add measures from [measures.dax](measures.dax) into their corresponding Display Folders.

```text
dim_category (1) ────── (*) fact_inventory (*) ────── (1) dim_pricing_segment
                            [1,800 SKUs]

fact_data_audit (standalone: 2 rows — Naive vs. Deduplicated)
```

---

## 2. Recommended 3-Page Canvas Layout (16:9, 1280×720)

### Page 1 — Executive Overview
**Header:** `Zepto Quick-Commerce Inventory & Pricing Strategy` + Subtitle: `1,800 Deduplicated SKUs · Snapshot Analysis`
- **Top Slicers (Horizontal/Dropdown):** `dim_category[category]`, `fact_inventory[stock_status]`, `fact_inventory[abc_tier]`
- **KPI Card Row (5 Cards):**
  1. `[Potential Inventory Value (Lakhs)]` → `₹10.58L`
  2. `[Total SKUs]` → `1,800`
  3. `[Out-of-Stock Rate %]` → `12.06%` *(Conditional font color: `[OOS Risk Color]`)*
  4. `[Total Discount Pool (INR)]` → `₹1,15,512`
  5. `[Revenue per kg (INR)]` → `₹363.07`
- **Main Visuals (2×2 Grid):**
  - *Top-Left (Clustered Bar Chart):* **Potential Value by Category** — Axis: `dim_category[category]`, Value: `[Potential Inventory Value (INR)]`
  - *Top-Right (Clustered Bar Chart):* **Stockout Rate by Category (%)** — Axis: `dim_category[category]`, Value: `[Out-of-Stock Rate %]`, Bar color FX: `[OOS Risk Color]`
  - *Bottom-Left (Donut Chart):* **Pareto / ABC Value Concentration** — Legend: `fact_inventory[abc_tier]`, Values: `[Potential Inventory Value (INR)]`
  - *Bottom-Right (Clustered Column Chart):* **Shelf Efficiency (₹ / kg)** — Axis: `dim_category[category]`, Value: `[Revenue per kg (INR)]`

### Page 2 — Pricing & Discount Leakage
- **KPI Card Row (4 Cards):** `[Q1 Discount Spend (INR)]` (`₹66,214`), `[Q1 Discount Share %]` (`57.3%`), `[Q1 SKU Count]` (`200`), `[Avg Discount %]` (`7.72%`)
- **Main Visuals:**
  - *Left (Clustered Bar Chart):* **Discount Spend by 2×2 Pricing Quadrant** — Axis: `dim_pricing_segment[short_label]`, Value: `[Total Discount Pool (INR)]` + Tooltip: `[Total SKUs]`, `[Discount Spend Share %]`
  - *Right (Scatter Chart):* **MRP vs. Discount % (SKU Leakage Map)** — X: `fact_inventory[mrp_inr]`, Y: `fact_inventory[discount_pct]`, Size: `[Total Discount Pool (INR)]`, Legend: `dim_pricing_segment[short_label]`, Details: `fact_inventory[name]`. Add constant reference lines at **MRP = ₹200** and **Discount = 10%**.
  - *Bottom (Table):* **Quadrant Action Matrix** — `pricing_segment`, `[Total SKUs]`, `[Avg MRP (INR)]`, `[Avg Discount %]`, `[Total Discount Pool (INR)]`, `[Discount Spend Share %]`, `recommended_action`

### Page 3 — Replenishment Risk & Data Hygiene Audit
- **Top Strip (Data Quality Callout Cards):**
  - `[Naive Pre-Dedup Value (INR)]` (`₹22,43,081`)
  - `[Potential Inventory Value (INR)]` (`₹10,58,454`)
  - `[Dedup Inflation Prevented %]` (`+111.9%`)
  - `[High-MRP OOS SKUs (>₹300)]`
  - `[Missing Weight Flagged SKUs]` (`2`)
- **Main Visuals:**
  - *Top-Left (Clustered Column Chart):* **Naive vs. Deduplicated Inventory Value** — Axis: `fact_data_audit[dataset_view]`, Value: `SUM(potential_revenue_inr)`
  - *Top-Right (Stacked Bar Chart):* **Weight Tier Profile (SKUs vs. Weight Share)** — Axis: `fact_inventory[weight_tier]`, Values: `[Total SKUs]` and `[Total Inventory Weight (kg)]`
  - *Bottom (Table with Conditional Formatting):* **High-MRP Out-of-Stock Priority List** — Filter `out_of_stock = TRUE` & `mrp_inr > 300`; columns: `name`, `category`, `mrp_inr`, `discount_pct`, `selling_price_inr`, `weight_gms`. Sort descending by `mrp_inr`.

---

## 3. Polish Checklist Before Publishing

- Turn **visual headers off** except on export/filter visuals for a clean executive look.
- Enable **Data Labels** on bar/column charts and hide redundant gridlines & axis titles.
- Set page **Wallpaper** color to `#EDEBF3` (already included in `zepto_theme.json`).
- Save final workbook as `powerbi/zepto_executive_dashboard.pbix` and add screenshots to `powerbi/screenshots/` for your GitHub README and portfolio.

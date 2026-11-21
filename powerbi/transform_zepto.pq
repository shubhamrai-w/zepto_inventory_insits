// =============================================================================
// Zepto Quick-Commerce Inventory & Pricing Analysis — Power Query (M) ETL
// Purpose: Reproduces `sql/02_data_cleaning_and_audit.sql` inside Power BI
//          directly from `data/zepto_v2.csv`.
// Usage:   Power BI Desktop -> Transform Data -> New Source -> Blank Query ->
//          Advanced Editor -> Paste this script -> Update `FilePath`.
// =============================================================================

let
    // Update this path to match your local repo location
    FilePath = "C:\Users\LENOVO\OneDrive\文档\Zepto_inventry_and _Bussiness_analysis\data\zepto_v2.csv",
    Source = Csv.Document(File.Contents(FilePath), [Delimiter=",", Columns=9, Encoding=65001, QuoteStyle=QuoteStyle.None]),
    PromotedHeaders = Table.PromoteHeaders(Source, [PromoteAllScalars=true]),
    TypedRaw = Table.TransformColumnTypes(
        PromotedHeaders,
        {
            {"Category", type text},
            {"name", type text},
            {"mrp", type number},
            {"discountPercent", type number},
            {"availableQuantity", Int64.Type},
            {"discountedSellingPrice", type number},
            {"weightInGms", type number},
            {"outOfStock", type logical},
            {"quantity", Int64.Type}
        }
    ),
    // Add row index to replicate deterministic SQL `ROW_NUMBER() ORDER BY sku_id ASC`
    AddedIndex = Table.AddIndexColumn(TypedRaw, "sku_id", 1, 1, Int64.Type),
    // Standardize whitespace
    TrimmedText = Table.TransformColumns(
        AddedIndex,
        {
            {"Category", Text.Trim, type text},
            {"name", Text.Trim, type text}
        }
    ),
    // Filter pricing & discount anomalies (removes 1 zero-MRP row)
    FilteredValid = Table.SelectRows(
        TrimmedText,
        each [mrp] > 0 and [discountedSellingPrice] > 0 and [discountPercent] >= 0 and [discountPercent] <= 100
    ),
    // Normalized SKU fingerprint for cross-category deduplication (3,731 -> 1,800)
    AddedNormName = Table.AddColumn(FilteredValid, "norm_name", each Text.Lower([name]), type text),
    Deduplicated = Table.Distinct(
        Table.Sort(AddedNormName, {{"sku_id", Order.Ascending}}),
        {"norm_name", "mrp", "discountedSellingPrice", "weightInGms", "quantity", "availableQuantity", "outOfStock"}
    ),
    RemovedHelper = Table.RemoveColumns(Deduplicated, {"norm_name"}),
    // Convert paise -> INR
    AddedMrpInr = Table.AddColumn(RemovedHelper, "mrp_inr", each Number.Round([mrp] / 100.0, 2), type number),
    AddedSellInr = Table.AddColumn(AddedMrpInr, "selling_price_inr", each Number.Round([discountedSellingPrice] / 100.0, 2), type number),
    // Business KPI columns
    AddedPotRev = Table.AddColumn(AddedSellInr, "potential_revenue_inr", each Number.Round([selling_price_inr] * [availableQuantity], 2), type number),
    AddedDiscVal = Table.AddColumn(AddedPotRev, "discount_value_inr", each Number.Round(([mrp_inr] - [selling_price_inr]) * [availableQuantity], 2), type number),
    AddedTotalWtKg = Table.AddColumn(AddedDiscVal, "total_weight_kg", each Number.Round(([weightInGms] * [availableQuantity]) / 1000.0, 3), type number),
    AddedMissWt = Table.AddColumn(AddedTotalWtKg, "has_missing_weight", each [weightInGms] <= 0, type logical),
    AddedWeightTier = Table.AddColumn(
        AddedMissWt,
        "weight_tier",
        each
            if [weightInGms] = 0 then "Unknown"
            else if [weightInGms] < 1000 then "Low (<1 kg)"
            else if [weightInGms] < 5000 then "Medium (1-5 kg)"
            else "Bulk (>=5 kg)",
        type text
    ),
    AddedPricingSegment = Table.AddColumn(
        AddedWeightTier,
        "pricing_segment",
        each
            if [mrp_inr] >= 200 and [discountPercent] >= 10 then "Q1: High MRP / High Discount"
            else if [mrp_inr] >= 200 and [discountPercent] < 10 then "Q2: High MRP / Low Discount"
            else if [mrp_inr] < 200 and [discountPercent] >= 10 then "Q3: Low MRP / High Discount"
            else "Q4: Low MRP / Low Discount",
        type text
    )
in
    AddedPricingSegment

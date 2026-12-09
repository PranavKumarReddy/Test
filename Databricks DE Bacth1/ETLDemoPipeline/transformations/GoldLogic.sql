-- ============================================================
-- Lakeflow Declarative Pipeline (SQL)
-- Gold layer: business-ready aggregates for reporting/BI
--
-- Reads from: silver_orders, silver_customers_scd2
--             (defined in silver_pipeline.sql - same pipeline)
--
-- Gold tables are Materialized Views: fully/incrementally
-- recomputed by the pipeline engine, always reflecting the
-- latest state of their underlying Silver tables.
-- ============================================================


-- ============================================================
-- GOLD: Daily revenue by region
-- One row per order_date + region, for trend dashboards.
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW workspace.gld.gold_daily_revenue_by_region
COMMENT 'Daily order volume and revenue, broken down by customer region'
AS
SELECT
    order_date,
    region,
    COUNT(DISTINCT order_id)        AS total_orders,
    SUM(amount_clean)               AS total_revenue,
    ROUND(AVG(amount_clean), 2)     AS avg_order_value
FROM workspace.slv.silver_orders
GROUP BY order_date, region;


-- ============================================================
-- GOLD: Customer summary (lifetime value)
-- One row per current customer, joined against their order
-- history. Only the CURRENT SCD2 version of each customer is
-- used (__END_AT IS NULL).
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW workspace.gld.gold_customer_summary
COMMENT 'Customer-level lifetime order summary, using current customer attributes'
AS
SELECT
    c.customer_id,
    c.customer_name,
    c.region,
    COUNT(o.order_id)               AS total_orders,
    SUM(o.amount_clean)             AS lifetime_revenue,
    ROUND(AVG(o.amount_clean), 2)   AS avg_order_value,
    MAX(o.order_date)               AS last_order_date
FROM workspace.slv.silver_customers_scd2 c
LEFT JOIN workspace.slv.silver_orders o
    ON c.customer_id = o.customer_id
WHERE c.__END_AT IS NULL        -- current version of the customer only
GROUP BY c.customer_id, c.customer_name, c.region;


-- ============================================================
-- GOLD: Monthly revenue trend (overall business KPI)
-- One row per calendar month, across all regions/customers.
-- ============================================================

CREATE OR REFRESH MATERIALIZED VIEW workspace.gld.gold_monthly_revenue_trend
COMMENT 'Overall monthly revenue trend for executive reporting'
AS
SELECT
    date_trunc('month', order_date) AS order_month,
    COUNT(DISTINCT order_id)        AS total_orders,
    COUNT(DISTINCT customer_id)     AS active_customers,
    SUM(amount_clean)               AS total_revenue
FROM workspace.slv.silver_orders
GROUP BY date_trunc('month', order_date)
ORDER BY order_month;

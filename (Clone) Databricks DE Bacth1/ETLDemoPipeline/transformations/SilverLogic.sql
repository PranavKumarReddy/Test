-- ============================================================
-- Lakeflow Declarative Pipeline (SQL)
-- Silver layer: deduplication + SCD handling on top of Bronze
--
-- Reads from: bronze_orders_enriched, raw_customers
--             (defined in bronze_pipeline.sql - same pipeline)
--
-- No raw_source_path / bronze_source_path references needed here:
-- Silver reads Delta tables already inside Unity Catalog, not
-- raw files from ADLS directly.
-- ============================================================


-- ============================================================
-- SILVER CUSTOMERS (SCD Type 2)
-- Tracks full history of customer attribute changes
-- (e.g. if a customer's region or name changes over time).
-- __START_AT / __END_AT columns are added automatically;
-- __END_AT IS NULL identifies the current active version.
-- ============================================================

CREATE OR REFRESH STREAMING TABLE workspace.slv.silver_customers_scd2
COMMENT 'Customer dimension with full SCD Type 2 history';

APPLY CHANGES INTO workspace.slv.silver_customers_scd2
FROM STREAM raw_customers
KEYS (customer_id) --PRIMARY KEYS
SEQUENCE BY _file_modification_time  --ORDER BY
STORED AS SCD TYPE 2;


-- ============================================================
-- SILVER ORDERS (SCD Type 1)
-- Deduplicates on order_id, keeping only the latest version of
-- each order (e.g. if a corrected record for the same order_id
-- is re-ingested later, it overwrites the earlier one).
-- No history is kept here - just the current state per order.
-- ============================================================

CREATE OR REFRESH STREAMING TABLE workspace.slv.silver_orders
COMMENT 'Deduplicated orders fact table - latest state per order_id';

APPLY CHANGES INTO workspace.slv.silver_orders
FROM STREAM bronze_orders_enriched
KEYS (order_id)
SEQUENCE BY _ingested_at
STORED AS SCD TYPE 1;

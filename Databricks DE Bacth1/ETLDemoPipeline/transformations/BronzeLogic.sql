-- ============================================================
-- Lakeflow Declarative Pipeline (SQL)
-- Raw -> Bronze layer: ADLS ingestion, join, and transformation
--
-- NOTE: This file contains ONLY dataset definitions (streaming
-- tables). Schema creation (CREATE SCHEMA ... MANAGED LOCATION)
-- is NOT included here - it must be run ONCE, separately, via
-- the SQL Editor or a setup script, BEFORE this pipeline runs.
--
-- Required pipeline configuration keys (set in Pipeline Settings
-- -> Advanced -> Configuration, or via JSON "configuration" block):
--   raw_source_path     e.g. abfss://raw-container@<account>.dfs.core.windows.net
--   bronze_source_path  e.g. abfss://bronze-container@<account>.dfs.core.windows.net
-- ============================================================


-- ============================================================
-- RAW LAYER
-- Ingests files directly from ADLS using Auto Loader (read_files)
-- ============================================================

-- Raw orders: ingested from JSON files landing in ADLS
CREATE OR REFRESH STREAMING TABLE raw_orders
COMMENT 'Raw orders ingested as-is from ADLS raw container (JSON)'
AS
SELECT *
FROM STREAM read_files(
  '${raw_source_path}/orders/',    --/volumes/myfiles/ETLDemoPiepline/orders/orders.json             --dynamic path
  format => 'json'
);


-- Raw customers: ingested from CSV files landing in ADLS
CREATE OR REFRESH STREAMING TABLE raw_customers
COMMENT 'Raw customers ingested as-is from ADLS raw container (CSV)'
AS
SELECT
  *,
  _metadata.file_modification_time AS _file_modification_time
FROM STREAM read_files(
  '${raw_source_path}/customers/',             --dynamic source path
  format => 'csv',
  header => 'true'
);


-- ============================================================
-- BRONZE LAYER
-- Join + light transformation on top of the raw tables
-- ============================================================

CREATE OR REFRESH STREAMING TABLE bronze_orders_enriched (
  CONSTRAINT valid_amount EXPECT (amount_clean IS NOT NULL) ON VIOLATION DROP ROW
)
COMMENT 'Orders joined with customer attributes; invalid/null-amount rows dropped'
AS
SELECT
    o.order_id,
    o.order_date,
    CAST(o.amount AS DECIMAL(10,2)) AS amount_clean,
    c.customer_id,
    c.customer_name,
    c.region,
    current_timestamp() AS _ingested_at
FROM STREAM raw_orders o
LEFT JOIN raw_customers c              -- static/lookup side of the join (no STREAM keyword)
    ON o.customer_id = c.customer_id
WHERE o.amount IS NOT NULL;

CREATE OR REFRESH MATERIALIZED view workspace.gld.vw_daily_inventory_today AS
SELECT * FROM  workspace.slv.daily_inventory
WHERE business_date <= CURRENT_DATE();

CREATE OR REFRESH STREAMING TABLE workspace.slv.dail_labour AS
SELECT * FROM STREAM READ_FILES (
  '/Volumes/workspace/default/my_files/rawcsv/',
  FORMAT => 'csv',
  SEP => ',',
  HEADER => 'true'
);

CREATE OR REFRESH STREAMING TABLE workspace.slv.daily_inventory AS
SELECT * FROM STREAM workspace.default.daily_inventory;
CREATE OR REFRESH MATERIALIZED view workspace.gld.vw_daily_inventory_today AS
SELECT * FROM  workspace.slv.daily_inventory
WHERE business_date <= CURRENT_DATE();
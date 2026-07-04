/*
================================================================================
  ShopDB / ShopDW | Master Execution Guide | SQL Server 2019+
  File    : 00_MASTER_EXECUTION_ORDER.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] این فایل خودش اجرا نمی‌شود — فقط ترتیب دقیق اجرای تمام فایل‌های
       پروژه را مستند می‌کند. هر فایل را به همین ترتیب در SSMS یا
       Azure Data Studio اجرا کنید. کل پروژه از صفر (بدون هیچ دیتابیس
       موجود) تا یک Data Warehouse کامل و قابل گزارش‌دهی بازسازی می‌شود.
  [EN] This file is not meant to be executed itself — it documents the
       exact order to run every file in the project. Run each file in
       this order using SSMS or Azure Data Studio. The entire project
       can be rebuilt from scratch (no existing databases) into a full,
       report-ready Data Warehouse.
================================================================================


====================== LAYER 1: OLTP (ShopDB) ======================
  1-OLTP/01_Create_Database.sql
  1-OLTP/02_Tables.sql
  1-OLTP/03_Constraints.sql
  1-OLTP/04_Seed_Data.sql              -- [FA] داده تمرینی، ~900 INSERT، چند دقیقه طول می‌کشد
  1-OLTP/05_Indexes.sql
  1-OLTP/06_Views.sql
  1-OLTP/07_Functions.sql
  1-OLTP/08_Procedures.sql
  1-OLTP/09_Triggers.sql
  1-OLTP/10_Metadata_Catalog.sql
  1-OLTP/11_Shipping_Procedures.sql
  1-OLTP/12_User_Management.sql        -- [FA] نیاز به دسترسی sysadmin (اختیاری)


====================== LAYER 2: ETL - Staging (inside ShopDB) ======================
  2-ETL/1-Staging/01_Create_Staging_Tables.sql
  2-ETL/1-Staging/02_Index_Staging.sql
  2-ETL/1-Staging/03_Constraints_Staging.sql
  2-ETL/1-Staging/06_DataQualityLog.sql   -- [FA] تعریف جدول/Procedure (قبل از اولین استفاده)


====================== LAYER 2: ETL - Procedures ======================
  2-ETL/2-Procedures/01_Load_Oltp_to_Stg.sql


====================== LAYER 3: DWH (ShopDW) - structure first ======================
  3-DWH/01_Create_Database.sql
  3-DWH/02_Dimensions.sql
  3-DWH/03_Facts.sql
  3-DWH/04_Populate_DimDate.sql
  3-DWH/05_Indexes.sql
  3-DWH/06_Views.sql
  3-DWH/08_Audit_Log.sql
  3-DWH/09_Data_Marts.sql


====================== LAYER 2: ETL - Procedures (Stg -> Dwh, needs ShopDW objects above) ======================
  2-ETL/2-Procedures/02_Load_Stg_to_Dwh_Dimensions.sql
  2-ETL/2-Procedures/03_Load_Stg_to_Dwh_Facts.sql


====================== FIRST DATA RUN ======================
  -- [FA] اجرای اولین بار برای پر کردن داده:
  EXEC ShopDB.Stg.usp_LoadAllStaging;
  EXEC ShopDB.Stg.usp_DataQualityCheck @BatchID = 1;       -- [FA] BatchID دلخواه برای اولین اجرا
  EXEC ShopDW.Dwh.usp_LoadAllDimensions;
  EXEC ShopDW.Dwh.usp_LoadAllFacts;
  EXEC ShopDW.mart.usp_LoadAllMarts;

  -- [FA] یا به‌جای ۵ خط بالا، یک‌بار اجرا کنید:
  -- [EN] Or instead of the 5 lines above, run once:
  2-ETL/3-Orchestration/01_Run_Full_ETL.sql


====================== VALIDATION ======================
  3-DWH/07_Validation.sql


====================== LAYER 4: Analytics (run any/all, order doesn't matter) ======================
  4-Analytics/5-Views/01_vw_SalesSummary.sql
  4-Analytics/5-Views/02_vw_ProductPerformance.sql
  4-Analytics/5-Views/03_vw_CustomerKPIs.sql
  4-Analytics/1-Core/*.sql
  4-Analytics/2-KPI/*.sql
  4-Analytics/3-Customer/*.sql
  4-Analytics/4-Advanced/*.sql


====================== OPTIONAL: Scheduled automation ======================
  2-ETL/3-Orchestration/02_Agent_Job_Setup.sql   -- [FA] نیاز به SQL Server Agent فعال


====================== POWER BI ======================
  5-PowerBI/ShopDB_Dashboard.pbix    -- [FA] طبق راهنمای 6-Docs/PowerBI_Menu_Guide.docx

================================================================================
*/

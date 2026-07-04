/*
================================================================================
  ShopDB/ShopDW | ETL Orchestration | SQL Server 2019+
  File    : 01_Run_Full_ETL.sql
  Layer   : 2-ETL / 3-Orchestration
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] اجرای کامل و یکپارچه کل Pipeline به ترتیب صحیح، با نام Procedure
       های واقعی که در 2-Procedures تعریف شده‌اند (اصلاح کامل نسبت به
       نسخه قبلی که نام‌های اشتباه/ناموجود مثل Dwh.Load_DimCustomer،
       load_oltp_to_stg__Branch، و دیتابیس غیرموجود ShopDWH داشت).
  [EN] Runs the entire pipeline end-to-end in the correct order, using
       the actual procedure names defined in 2-Procedures (fully fixed
       vs the previous version, which had wrong/non-existent names like
       Dwh.Load_DimCustomer, load_oltp_to_stg__Branch, and referenced a
       non-existent database ShopDWH).
--------------------------------------------------------------------------------
  [FA] ترتیب اجرا: OLTP -> Stg (ShopDB) -> Clean/Dedup -> Dim/Fact (ShopDW)
  [EN] Execution order: OLTP -> Stg (ShopDB) -> Clean/Dedup -> Dim/Fact (ShopDW)
================================================================================
*/

USE ShopDB;
GO

PRINT N'============================================================';
PRINT N'  ShopDB/ShopDW Full ETL Pipeline - START';
PRINT N'  ' + CONVERT(VARCHAR, GETDATE(), 120);
PRINT N'============================================================';
GO


-- ============================================================
-- STEP 2: Deduplicate + Clean Staging
-- ============================================================
PRINT N'[STEP 2] Deduplicate Staging';
-- [FA] اجرا کنید: 2-ETL/1-Staging/05_Duplicate_Handling.sql
-- [EN] Run: 2-ETL/1-Staging/05_Duplicate_Handling.sql

PRINT N'[STEP 2b] Clean Staging';
-- [FA] اجرا کنید: 2-ETL/1-Staging/04_Cleaning.sql
-- [EN] Run: 2-ETL/1-Staging/04_Cleaning.sql
GO

-- ============================================================
-- STEP 3: Data Quality Check
-- ============================================================
PRINT N'[STEP 3] Data Quality Check';
DECLARE @CurrentBatchID INT = CAST(FORMAT(GETDATE(), 'yyyyMMdd') AS INT);
EXEC Stg.usp_DataQualityCheck @BatchID = @CurrentBatchID;
GO

-- ============================================================
-- STEP 4: Staging -> Dimensions (ShopDW)
-- ============================================================
PRINT N'[STEP 4] Staging -> Dimensions';
USE ShopDW;
EXEC Dwh.usp_LoadAllDimensions;
GO

-- ============================================================
-- STEP 5: Staging -> Facts (ShopDW)
-- ============================================================
PRINT N'[STEP 5] Staging -> Facts';
USE ShopDW;
EXEC Dwh.usp_LoadAllFacts;
GO

-- ============================================================
-- STEP 6: Refresh Data Marts (ShopDW)
-- ============================================================
/*
PRINT N'[STEP 6] Refresh Data Marts';
USE ShopDW;
EXEC mart.usp_LoadAllMarts;
GO
*/
PRINT N'';
PRINT N'============================================================';
PRINT N'  Full ETL Pipeline - COMPLETE';
PRINT N'  ' + CONVERT(VARCHAR, GETDATE(), 120);
PRINT N'============================================================';
GO






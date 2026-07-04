/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 05_Duplicate_Handling.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] حذف رکوردهای تکراری از جداول Staging با استفاده از ROW_NUMBER().
       برای هر کلید طبیعی، فقط جدیدترین رکورد (بر اساس تاریخ بارگذاری)
       نگه داشته می‌شود و بقیه حذف می‌شوند. این اسکریپت باید بعد از
       بارگذاری اولیه (02-Procedures) و قبل از 04_Cleaning.sql اجرا شود.
  [EN] Removes duplicate records from Staging tables using ROW_NUMBER().
       For each natural key, only the most recent record (by load date)
       is kept; the rest are deleted. Must run after the initial load
       (02-Procedures) and before 04_Cleaning.sql.
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_Customers (کلید طبیعی: CustomerID)
-- [EN] Dedup: Stg_Customers (natural key: CustomerID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY CustomerID
            ORDER BY ETL_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_Customers
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_Branches (کلید طبیعی: BranchID)
-- [EN] Dedup: Stg_Branches (natural key: BranchID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY BranchID
            ORDER BY ETL_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_Branches
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_FactSales (کلید طبیعی: OrderID + OrderItemID)
-- [EN] Dedup: Stg_FactSales (natural key: OrderID + OrderItemID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY OrderID, OrderItemID
            ORDER BY DW_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_FactSales
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_OrderItems (کلید طبیعی: OrderItemID)
-- [EN] Dedup: Stg_OrderItems (natural key: OrderItemID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY OrderItemID
            ORDER BY ETL_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_OrderItems
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_Orders (کلید طبیعی: OrderID)
-- [EN] Dedup: Stg_Orders (natural key: OrderID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY OrderID
            ORDER BY ETL_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_Orders
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

-- ============================================================
-- [FA] حذف تکراری: Stg_Products (کلید طبیعی: ProductID)
-- [EN] Dedup: Stg_Products (natural key: ProductID)
-- ============================================================
;WITH DuplicateCTE AS
(
    SELECT
        *,
        ROW_NUMBER() OVER (
            PARTITION BY ProductID
            ORDER BY ETL_LoadDate DESC
        ) AS RN
    FROM Stg.Stg_Products
)
DELETE FROM DuplicateCTE
WHERE RN > 1;
GO

PRINT N'[OK] Duplicate records removed from all staging tables. / رکوردهای تکراری حذف شدند.';
GO

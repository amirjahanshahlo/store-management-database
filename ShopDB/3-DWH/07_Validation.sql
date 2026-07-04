/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 07_Validation.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] اعتبارسنجی کامل Data Warehouse پس از هر اجرای ETL.
       تمام ارجاعات جدول با پیشوند Schema صحیح (Dwh.) اصلاح شده‌اند.
  [EN] Full Data Warehouse validation after every ETL run.
       All table references corrected to use the proper schema prefix (Dwh.).
================================================================================
*/

USE ShopDW;
GO

PRINT N'============================================================';
PRINT N'  ShopDW v5.0 - DATA WAREHOUSE VALIDATION';
PRINT N'  Run at: ' + CONVERT(VARCHAR, GETDATE(), 120);
PRINT N'============================================================';
GO

-- ============================================================
-- [1] شمارش رکوردهای هر جدول
-- [EN] Record count per table
-- ============================================================
PRINT N'';
PRINT N'[1] Record Counts';

SELECT TableName, RecordCount FROM
(
    SELECT 'DimCustomer'   AS TableName, COUNT(*) AS RecordCount FROM Dwh.DimCustomer
    UNION ALL SELECT 'DimProduct',  COUNT(*) FROM Dwh.DimProduct
    UNION ALL SELECT 'DimBranch',   COUNT(*) FROM Dwh.DimBranch
    UNION ALL SELECT 'DimDate',     COUNT(*) FROM Dwh.DimDate
    UNION ALL SELECT 'FactSales',   COUNT(*) FROM Dwh.FactSales
    UNION ALL SELECT 'FactReturns', COUNT(*) FROM Dwh.FactReturns
) counts
ORDER BY TableName;
GO

-- ============================================================
-- [2] بررسی FK های NULL در FactSales (باید همه صفر باشند)
-- [EN] NULL FK check on FactSales (should all be 0)
-- ============================================================
PRINT N'';
PRINT N'[2] FactSales - NULL Foreign Key Check (should all be 0)';

SELECT
    SUM(CASE WHEN DateKey     IS NULL THEN 1 ELSE 0 END) AS NullDateKeys,
    SUM(CASE WHEN CustomerKey IS NULL THEN 1 ELSE 0 END) AS NullCustomerKeys,
    SUM(CASE WHEN ProductKey  IS NULL THEN 1 ELSE 0 END) AS NullProductKeys,
    SUM(CASE WHEN BranchKey   IS NULL THEN 1 ELSE 0 END) AS NullBranchKeys
FROM Dwh.FactSales;
GO

-- ============================================================
-- [3] بررسی Orphan Records در FactSales
-- [EN] Orphan record check on FactSales
-- ============================================================
PRINT N'';
PRINT N'[3] FactSales - Orphan Record Check (should all be 0)';

SELECT COUNT(*) AS OrphanCustomers FROM Dwh.FactSales f LEFT JOIN Dwh.DimCustomer c ON f.CustomerKey = c.CustomerKey WHERE c.CustomerKey IS NULL;
SELECT COUNT(*) AS OrphanProducts  FROM Dwh.FactSales f LEFT JOIN Dwh.DimProduct  p ON f.ProductKey  = p.ProductKey  WHERE p.ProductKey  IS NULL;
SELECT COUNT(*) AS OrphanBranches  FROM Dwh.FactSales f LEFT JOIN Dwh.DimBranch   b ON f.BranchKey   = b.BranchKey   WHERE b.BranchKey   IS NULL;
SELECT COUNT(*) AS OrphanDates     FROM Dwh.FactSales f LEFT JOIN Dwh.DimDate     d ON f.DateKey     = d.DateKey     WHERE d.DateKey     IS NULL;
GO

-- ============================================================
-- [4] بررسی مقادیر منفی نامعتبر
-- [EN] Negative value check
-- ============================================================
PRINT N'';
PRINT N'[4] FactSales - Negative Value Check (should all be 0)';

SELECT
    SUM(CASE WHEN Qty         < 0 THEN 1 ELSE 0 END) AS NegativeQty,
    SUM(CASE WHEN SalesAmount < 0 THEN 1 ELSE 0 END) AS NegativeSales,
    SUM(CASE WHEN UnitPrice   < 0 THEN 1 ELSE 0 END) AS NegativePrices
FROM Dwh.FactSales;
GO

-- ============================================================
-- [5] خلاصه KPI کلی
-- [EN] Overall KPI summary
-- ============================================================
PRINT N'';
PRINT N'[5] KPI Summary';

SELECT
    COUNT(DISTINCT OrderID)        AS TotalOrders,
    COUNT(DISTINCT CustomerKey)    AS UniqueCustomers,
    COUNT(DISTINCT ProductKey)     AS UniqueProducts,
    SUM(Qty)                       AS TotalUnitsSold,
    SUM(SalesAmount)                AS GrossRevenue,
    SUM(DiscountAmount)             AS TotalDiscounts,
    SUM(FinalAmount)                AS NetRevenue,
    SUM(ProfitAmount)               AS TotalProfit,
    ROUND(AVG(FinalAmount), 2)      AS AvgOrderValue,
    ROUND(SUM(ProfitAmount) * 100.0 / NULLIF(SUM(SalesAmount), 0), 2) AS ProfitMarginPct
FROM Dwh.FactSales;
GO

-- ============================================================
-- [6] اعتبارسنجی FactReturns (جدید)
-- [EN] FactReturns validation (new)
-- ============================================================
PRINT N'';
PRINT N'[6] FactReturns - NULL FK and Orphan Check';

SELECT
    SUM(CASE WHEN DateKey     IS NULL THEN 1 ELSE 0 END) AS NullDateKeys,
    SUM(CASE WHEN CustomerKey IS NULL THEN 1 ELSE 0 END) AS NullCustomerKeys,
    SUM(CASE WHEN ProductKey  IS NULL THEN 1 ELSE 0 END) AS NullProductKeys,
    SUM(CASE WHEN BranchKey   IS NULL THEN 1 ELSE 0 END) AS NullBranchKeys
FROM Dwh.FactReturns;

-- [FA] بررسی منطقی بودن BranchKey در FactReturns
--      (هیچ مرجوعی نباید BranchKey با شعبه‌ای متفاوت از سفارش اصلی‌اش داشته باشد)
-- [EN] Sanity check that FactReturns.BranchKey is consistent
--      (no return should have a branch different from its original order)
PRINT N'[6b] FactReturns.BranchKey vs original order branch (should be 0 mismatches)';
SELECT COUNT(*) AS MismatchedBranchKeys
FROM Dwh.FactReturns r
INNER JOIN Dwh.FactSales s ON r.OrderID = s.OrderID
WHERE r.BranchKey <> s.BranchKey;
GO

-- ============================================================
-- [7] نمونه داده
-- [EN] Sample data
-- ============================================================
PRINT N'';
PRINT N'[7] Sample FactSales Records (Top 20)';

SELECT TOP 20
    d.FullDate, c.FullName, p.ProductName, b.BranchName, f.Qty, f.SalesAmount, f.ProfitAmount
FROM Dwh.FactSales f
INNER JOIN Dwh.DimDate     d ON f.DateKey     = d.DateKey
INNER JOIN Dwh.DimCustomer c ON f.CustomerKey = c.CustomerKey
INNER JOIN Dwh.DimProduct  p ON f.ProductKey  = p.ProductKey
INNER JOIN Dwh.DimBranch   b ON f.BranchKey   = b.BranchKey
ORDER BY f.SalesKey;
GO

PRINT N'';
PRINT N'============================================================';
PRINT N'[DONE] Validation completed. / اعتبارسنجی کامل شد.';
PRINT N'============================================================';
GO

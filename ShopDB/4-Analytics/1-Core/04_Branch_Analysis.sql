/*
================================================================================
  ShopDW  |  Analytics — Branch Analysis  |  SQL Server 2019+
  File    : 05_Branch_Analysis.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل عملکرد شعب فروشگاه.
  [EN] Store branch performance analysis.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- ANALYSIS 1: رتبه‌بندی شعب بر اساس درآمد
-- [FA] با سهم از کل و تعداد سفارش
-- [EN] Branch ranking by revenue with share and order count
-- ============================================================
PRINT N'[1] Branch Performance Ranking';

SELECT
    ROW_NUMBER() OVER (ORDER BY SUM(SalesAmount) DESC) AS Rank,
    BranchName,
    BranchCity,
    COUNT(DISTINCT OrderID)         AS TotalOrders,
    COUNT(DISTINCT CustomerID)      AS UniqueCustomers,
    SUM(Qty)                        AS TotalUnitsSold,
    SUM(SalesAmount)                AS Revenue,
    SUM(ProfitAmount)               AS Profit,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                               AS ProfitMarginPct,
    ROUND(
        SUM(SalesAmount) * 100.0
        / SUM(SUM(SalesAmount)) OVER (),
        2
    )                               AS RevenueSharePct
FROM Analytics.vw_SalesDetail
GROUP BY BranchName, BranchCity
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 2: برترین شعبه
-- [FA] فقط شعبه اول
-- [EN] Only the top branch
-- ============================================================
PRINT N'[2] Top Branch';

SELECT TOP 1
    BranchName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY BranchName
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 3: فروش ماهانه هر شعبه
-- [FA] روند فروش هر شعبه در طول زمان
-- [EN] Monthly sales trend per branch
-- ============================================================
PRINT N'[3] Monthly Sales per Branch';

SELECT
    BranchName,
    Year,
    Month,
    MonthName,
    SUM(SalesAmount)        AS Revenue,
    COUNT(DISTINCT OrderID) AS Orders
FROM Analytics.vw_SalesDetail
GROUP BY BranchName, Year, Month, MonthName
ORDER BY BranchName, Year, Month;
GO


-- ============================================================
-- ANALYSIS 4: محبوب‌ترین محصولات هر شعبه
-- [FA] در هر شعبه چه محصولاتی بیشتر فروش دارند
-- [EN] Most popular products per branch
-- ============================================================
PRINT N'[4] Top Products per Branch';

WITH RankedProducts AS
(
    SELECT
        BranchName,
        ProductName,
        CategoryName,
        SUM(Qty)            AS UnitsSold,
        SUM(SalesAmount)    AS Revenue,
        ROW_NUMBER() OVER
        (
            PARTITION BY BranchName
            ORDER BY SUM(SalesAmount) DESC
        )                   AS Rank
    FROM Analytics.vw_SalesDetail
    GROUP BY BranchName, ProductName, CategoryName
)
SELECT
    BranchName,
    Rank,
    ProductName,
    CategoryName,
    UnitsSold,
    Revenue
FROM RankedProducts
WHERE Rank <= 5
ORDER BY BranchName, Rank;
GO

/*
================================================================================
  ShopDW  |  Analytics — Product Analysis  |  SQL Server 2019+
  File    : 03_Product_Analysis.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل عملکرد محصولات و دسته‌بندی‌ها.
  [EN] Product and category performance analysis.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- ANALYSIS 1: پرفروش‌ترین محصولات بر اساس تعداد
-- [FA] با رتبه‌بندی و سهم از کل فروش
-- [EN] Best-selling products by quantity with rank and share
-- ============================================================
PRINT N'[1] Top 20 Products by Units Sold';

SELECT TOP 20
    ROW_NUMBER() OVER (ORDER BY SUM(Qty) DESC) AS Rank,
    ProductName,
    CategoryName,
    BrandName,
    SUM(Qty)                AS TotalUnitsSold,
    SUM(SalesAmount)        AS Revenue,
    ROUND(
        SUM(Qty) * 100.0
        / SUM(SUM(Qty)) OVER (),
        2
    )                       AS UnitSharePct
FROM Analytics.vw_SalesDetail
GROUP BY ProductName, CategoryName, BrandName
ORDER BY TotalUnitsSold DESC;
GO


-- ============================================================
-- ANALYSIS 2: سودآورترین محصولات
-- [FA] بالاترین سود مطلق و درصد حاشیه سود
-- [EN] Most profitable products by absolute profit and margin
-- ============================================================
PRINT N'[2] Top 20 Products by Profit';

SELECT TOP 20
    ROW_NUMBER() OVER (ORDER BY SUM(ProfitAmount) DESC) AS Rank,
    ProductName,
    CategoryName,
    SUM(SalesAmount)        AS Revenue,
    SUM(ProfitAmount)       AS TotalProfit,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                       AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY ProductName, CategoryName
ORDER BY TotalProfit DESC;
GO


-- ============================================================
-- ANALYSIS 3: عملکرد دسته‌بندی‌ها
-- [FA] مقایسه کامل دسته‌بندی‌ها
-- [EN] Full category performance comparison
-- ============================================================
PRINT N'[3] Category Performance';

SELECT
    CategoryName,
    COUNT(DISTINCT ProductID)   AS ProductCount,
    SUM(Qty)                    AS TotalUnitsSold,
    SUM(SalesAmount)            AS Revenue,
    SUM(ProfitAmount)           AS Profit,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                           AS ProfitMarginPct,
    ROUND(
        SUM(SalesAmount) * 100.0
        / SUM(SUM(SalesAmount)) OVER (),
        2
    )                           AS RevenueSharePct
FROM Analytics.vw_SalesDetail
GROUP BY CategoryName
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 4: محصولات ضعیف (Low Performers)
-- [FA] 10 محصول با کمترین فروش
-- [EN] Bottom 10 products by revenue
-- ============================================================
PRINT N'[4] Low Performing Products (Bottom 10)';

SELECT TOP 10
    ProductName,
    CategoryName,
    SUM(Qty)            AS TotalUnitsSold,
    SUM(SalesAmount)    AS Revenue,
    SUM(ProfitAmount)   AS Profit
FROM Analytics.vw_SalesDetail
GROUP BY ProductName, CategoryName
ORDER BY Revenue ASC;
GO


-- ============================================================
-- ANALYSIS 5: عملکرد برندها
-- [FA] کدام برند بیشترین فروش و سود را دارد
-- [EN] Brand performance ranking
-- ============================================================
PRINT N'[5] Brand Performance';

SELECT
    BrandName,
    COUNT(DISTINCT ProductID)   AS ProductCount,
    SUM(Qty)                    AS TotalUnitsSold,
    SUM(SalesAmount)            AS Revenue,
    SUM(ProfitAmount)           AS Profit,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                           AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY BrandName
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 6: محصولات بر اساس فصل
-- [FA] کدام محصول در کدام فصل بهتر می‌فروشد
-- [EN] Product sales performance by quarter
-- ============================================================
PRINT N'[6] Seasonal Product Performance';

SELECT
    CategoryName,
    Quarter,
    Year,
    SUM(Qty)            AS UnitsSold,
    SUM(SalesAmount)    AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY CategoryName, Quarter, Year
ORDER BY CategoryName, Year, Quarter;
GO

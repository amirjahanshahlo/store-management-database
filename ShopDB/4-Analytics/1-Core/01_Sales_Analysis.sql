/*
================================================================================
  ShopDW  |  Analytics — Sales Analysis  |  SQL Server 2019+
  File    : 01_Sales_Analysis.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل فروش از زوایای مختلف.
       تمام کوئری‌ها از Analytics.vw_SalesDetail استفاده می‌کنند.
  [EN] Sales analysis from multiple angles.
       All queries use vw_SalesDetail.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- ANALYSIS 1: روند فروش ماهانه
-- [FA] درآمد، سود، و تعداد فروش به تفکیک ماه
-- [EN] Revenue, profit, and units sold per month
-- ============================================================
PRINT N'[1] Monthly Sales Trend';

SELECT
    Year,
    Month,
    MonthName,
    SUM(Qty)            AS TotalUnits,
    SUM(SalesAmount)    AS Revenue,
    SUM(ProfitAmount)   AS Profit,
    ROUND(
        SUM(ProfitAmount) * 100.0 / NULLIF(SUM(SalesAmount), 0),
        2
    )                   AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY Year, Month, MonthName
ORDER BY Year, Month;
GO


-- ============================================================
-- ANALYSIS 2: عملکرد سالانه + رشد نسبت به سال قبل
-- [FA] مقایسه درآمد سال جاری با سال قبل (YoY Growth)
-- [EN] Year-over-year revenue growth
-- ============================================================
PRINT N'[2] Yearly Performance + YoY Growth';

WITH YearlySales AS
(
    SELECT
        Year,
        SUM(SalesAmount)    AS Revenue,
        SUM(ProfitAmount)   AS Profit,
        SUM(Qty)            AS TotalUnits
    FROM Analytics.vw_SalesDetail
    GROUP BY Year
)
SELECT
    Year,
    Revenue,
    Profit,
    TotalUnits,
    LAG(Revenue) OVER (ORDER BY Year)  AS PrevYearRevenue,
    ROUND(
        (Revenue - LAG(Revenue) OVER (ORDER BY Year))
        * 100.0
        / NULLIF(LAG(Revenue) OVER (ORDER BY Year), 0),
        2
    )                                         AS YoYGrowthPct
FROM YearlySales
ORDER BY Year;
GO


-- ============================================================
-- ANALYSIS 3: میانگین ارزش سفارش (AOV)
-- [FA] Average Order Value به تفکیک سال
-- [EN] Average Order Value per year
-- ============================================================
PRINT N'[3] Average Order Value by Year';

SELECT
    Year,
    COUNT(DISTINCT OrderID)                 AS TotalOrders,
    ROUND(SUM(FinalAmount)
          / NULLIF(COUNT(DISTINCT OrderID), 0), 2) AS AOV
FROM Analytics.vw_SalesDetail
GROUP BY Year
ORDER BY Year;
GO


-- ============================================================
-- ANALYSIS 4: برترین روزهای فروش
-- [FA] 10 روزی که بیشترین درآمد داشتند
-- [EN] Top 10 days by revenue
-- ============================================================
PRINT N'[4] Top 10 Sales Days';

SELECT TOP 10
    FullDate,
    DayOfWeek,
    COUNT(DISTINCT OrderID) AS TotalOrders,
    SUM(SalesAmount)        AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY FullDate, DayOfWeek
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 5: فروش بر اساس دسته‌بندی محصول
-- [FA] کدام دسته‌بندی بیشترین درآمد و سود را دارد
-- [EN] Which category generates the most revenue and profit
-- ============================================================
PRINT N'[5] Sales by Category';

SELECT
    CategoryName,
    SUM(Qty)            AS UnitsSold,
    SUM(SalesAmount)    AS Revenue,
    SUM(ProfitAmount)   AS Profit,
    ROUND(
        SUM(SalesAmount) * 100.0
        / SUM(SUM(SalesAmount)) OVER (),
        2
    )                   AS RevenueSharePct
FROM Analytics.vw_SalesDetail
GROUP BY CategoryName
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 6: عملکرد روزهای هفته
-- [FA] آیا آخر هفته فروش بیشتری دارد؟
-- [EN] Do weekends outperform weekdays?
-- ============================================================
PRINT N'[6] Weekday vs Weekend Performance';

SELECT
    D.DayName,
    A.IsWeekend,
    COUNT(DISTINCT A.OrderID) AS TotalOrders,
    SUM(A.SalesAmount)        AS Revenue,
    ROUND(AVG(A.FinalAmount), 2) AS AvgOrderValue
FROM Analytics.vw_SalesDetail AS A JOIN Dwh.DimDate AS D ON A.DateKey = D.DateKey
GROUP BY D.DayName, A.IsWeekend
ORDER BY
    CASE DayName
        WHEN N'یکشنبه'    THEN 1
        WHEN N'دوشنبه'    THEN 2
        WHEN N'سه‌شنبه'   THEN 3
        WHEN N'چهارشنبه' THEN 4
        WHEN N'پنجشنبه'  THEN 5
        WHEN N'جمعه'    THEN 6
        WHEN N'شنبه'  THEN 7
    END;
GO





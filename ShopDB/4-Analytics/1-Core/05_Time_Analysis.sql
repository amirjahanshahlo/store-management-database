/*
================================================================================
  ShopDW  |  Analytics — Time Analysis  |  SQL Server 2019+
  File    : 06_Time_Analysis.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل زمانی فروش: فصلی، ماهانه، هفتگی.
  [EN] Time-based sales analysis: quarterly, monthly, weekly.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- ANALYSIS 1: عملکرد فصلی
-- [FA] فروش به تفکیک فصل و سال
-- [EN] Sales by quarter and year
-- ============================================================
PRINT N'[1] Quarterly Analysis';

SELECT
    Year,
    Quarter,
    SUM(Qty)                        AS TotalUnits,
    SUM(SalesAmount)                AS Revenue,
    SUM(ProfitAmount)               AS Profit,
    COUNT(DISTINCT OrderID)         AS TotalOrders,
    ROUND(
        SUM(SalesAmount) * 100.0
        / SUM(SUM(SalesAmount)) OVER (PARTITION BY Year),
        2
    )                               AS QuarterShareOfYear
FROM Analytics.vw_SalesDetail
GROUP BY Year, Quarter
ORDER BY Year, Quarter;
GO


-- ============================================================
-- ANALYSIS 2: روند ماهانه (Cross-Year)
-- [FA] میانگین فروش هر ماه در تمام سال‌ها
-- [EN] Average monthly sales across all years
-- ============================================================
PRINT N'[2] Monthly Trend (All Years Combined)';

SELECT
    Month,
    MonthName,
    COUNT(DISTINCT Year)          AS YearsIncluded,
    SUM(SalesAmount)                    AS TotalRevenue,
    ROUND(AVG(SalesAmount), 0)          AS AvgRevenue,
    SUM(Qty)                            AS TotalUnits
FROM Analytics.vw_SalesDetail
GROUP BY Month, MonthName
ORDER BY Month;
GO


-- ============================================================
-- ANALYSIS 3: عملکرد روزهای هفته
-- [FA] فروش بر اساس روز هفته
-- [EN] Sales performance by weekday
-- ============================================================
PRINT N'[3] Weekday Performance';

SELECT
    DayOfWeek,
    IsWeekend,
    COUNT(DISTINCT OrderID)         AS TotalOrders,
    SUM(SalesAmount)                AS Revenue,
    ROUND(AVG(FinalAmount), 0)      AS AvgOrderValue
FROM Analytics.vw_SalesDetail
GROUP BY  DayOfWeek, IsWeekend
ORDER BY DayOfWeek;
GO


-- ============================================================
-- ANALYSIS 4: بهترین ماه
-- [FA] کدام ماه بیشترین فروش تاریخی را داشته
-- [EN] Which single month had the highest revenue ever
-- ============================================================
PRINT N'[4] Best Sales Month Ever';

SELECT TOP 1
    Year,
    MonthName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY Year, MonthName, Month
ORDER BY Revenue DESC;
GO


-- ============================================================
-- ANALYSIS 5: Cumulative Revenue (Running Total)
-- [FA] درآمد تجمیعی ماه به ماه در هر سال
-- [EN] Cumulative revenue month by month per year
-- ============================================================
PRINT N'[5] Cumulative Revenue by Month';

SELECT
    Year,
    Month,
    MonthName,
    SUM(SalesAmount)    AS MonthlyRevenue,
    SUM(SUM(SalesAmount)) OVER
    (
        PARTITION BY Year
        ORDER BY Month
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    )                   AS CumulativeRevenue
FROM Analytics.vw_SalesDetail
GROUP BY Year, Month, MonthName
ORDER BY Year, Month;
GO


-- ============================================================
-- ANALYSIS 6: نیمه اول در مقابل نیمه دوم سال
-- [FA] H1 vs H2 برای هر سال
-- [EN] H1 vs H2 comparison per year
-- ============================================================
PRINT N'[6] First Half vs Second Half of Year';

SELECT
    Year,
    Month,
    CASE Month
        WHEN 1 THEN 'H1 (Jan-Jun)'
        WHEN 2 THEN 'H2 (Jul-Dec)'
    END                             AS HalfYear,
    SUM(SalesAmount)                AS Revenue,
    COUNT(DISTINCT OrderID)         AS TotalOrders
FROM Analytics.vw_SalesDetail
GROUP BY Year, Month
ORDER BY Year, Month;
GO

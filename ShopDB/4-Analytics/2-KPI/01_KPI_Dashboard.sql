/*
================================================================================
  ShopDW  |  Analytics — KPI Dashboard  |  SQL Server 2019+
  File    : 04_KPI_Dashboard.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] داشبورد KPI های کلیدی کسب‌وکار.
       این فایل یک نگاه کلی و سریع به وضعیت فروشگاه می‌دهد.
  [EN] Key Business KPI Dashboard.
       Provides a quick overall view of store performance.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- KPI 1: خلاصه کلی کسب‌وکار
-- [FA] مهم‌ترین اعداد در یک کوئری
-- [EN] Most important numbers in a single query
-- ============================================================
PRINT N'[KPI-1] Business Overview';

SELECT
    COUNT(DISTINCT OrderID)             AS TotalOrders,
    COUNT(DISTINCT CustomerID)          AS TotalUniqueCustomers,
    COUNT(DISTINCT ProductID)           AS TotalProducts,
    COUNT(DISTINCT BranchID)            AS TotalBranches,
    SUM(Qty)                            AS TotalUnitsSold,
    ROUND(SUM(SalesAmount), 0)          AS GrossRevenue,
    ROUND(SUM(DiscountAmount), 0)       AS TotalDiscounts,
    ROUND(SUM(FinalAmount), 0)          AS NetRevenue,
    ROUND(SUM(ProfitAmount), 0)         AS TotalProfit,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                                   AS ProfitMarginPct,
    ROUND(
        SUM(FinalAmount)
        / NULLIF(COUNT(DISTINCT OrderID), 0),
        0
    )                                   AS AvgOrderValue,
    ROUND(
        SUM(FinalAmount)
        / NULLIF(COUNT(DISTINCT CustomerID), 0),
        0
    )                                   AS RevenuePerCustomer
FROM Analytics.vw_SalesDetail;
GO


-- ============================================================
-- KPI 2: عملکرد ماه جاری در مقابل ماه قبل
-- [FA] مقایسه این ماه با ماه قبل
-- [EN] Current month vs previous month comparison
-- ============================================================
PRINT N'[KPI-2] Current Month vs Previous Month';

WITH MonthlyData AS
(
    SELECT
        Year,
        Month,
        SUM(SalesAmount)                AS Revenue,
        COUNT(DISTINCT OrderID)         AS Orders,
        ROW_NUMBER() OVER
            (ORDER BY Year DESC, Month DESC) AS RowNum
    FROM Analytics.vw_SalesDetail
    GROUP BY Year, Month
)
SELECT
    cur.Year      AS CurYear,
    cur.Month     AS CurMonth,
    cur.Revenue         AS CurRevenue,
    cur.Orders          AS CurOrders,
    prv.Revenue         AS PrevRevenue,
    prv.Orders          AS PrevOrders,
    ROUND(
        (cur.Revenue - prv.Revenue) * 100.0
        / NULLIF(prv.Revenue, 0),
        2
    )                   AS MoMGrowthPct
FROM MonthlyData cur
LEFT JOIN MonthlyData prv ON prv.RowNum = cur.RowNum + 1
WHERE cur.RowNum = 1;
GO


-- ============================================================
-- KPI 3: بهترین‌های هر بخش
-- [FA] برترین محصول، مشتری، شعبه، و دسته‌بندی
-- [EN] Best performer in each dimension
-- ============================================================
PRINT N'[KPI-3] Top Performers per Category';

-- بهترین محصول | Best product
SELECT TOP 1
    'Best Product'      AS KPI,
    ProductName         AS Name,
    SUM(SalesAmount)    AS Value
FROM Analytics.vw_SalesDetail
GROUP BY ProductName
ORDER BY Value DESC;

-- بهترین مشتری | Best customer
SELECT TOP 1
    'Best Customer'     AS KPI,
    FullName            AS Name,
    SUM(SalesAmount)    AS Value
FROM Analytics.vw_SalesDetail
GROUP BY FullName
ORDER BY Value DESC;

-- بهترین شعبه | Best branch
SELECT TOP 1
    'Best Branch'       AS KPI,
    BranchName          AS Name,
    SUM(SalesAmount)    AS Value
FROM Analytics.vw_SalesDetail
GROUP BY BranchName
ORDER BY Value DESC;

-- بهترین دسته‌بندی | Best category
SELECT TOP 1
    'Best Category'     AS KPI,
    CategoryName        AS Name,
    SUM(SalesAmount)    AS Value
FROM Analytics.vw_SalesDetail
GROUP BY CategoryName
ORDER BY Value DESC;
GO


-- ============================================================
-- KPI 4: نرخ Retention مشتریان
-- [FA] چه درصدی از مشتریان بیش از یک بار خرید کرده‌اند
-- [EN] What percentage of customers made more than one purchase
-- ============================================================
PRINT N'[KPI-4] Customer Retention Rate';

WITH CustOrders AS
(
    SELECT
        CustomerID,
        COUNT(DISTINCT OrderID) AS OrderCount
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID
)
SELECT
    COUNT(*)                                        AS TotalCustomers,
    SUM(CASE WHEN OrderCount > 1 THEN 1 ELSE 0 END) AS ReturnCustomers,
    ROUND(
        SUM(CASE WHEN OrderCount > 1 THEN 1 ELSE 0 END)
        * 100.0 / NULLIF(COUNT(*), 0),
        2
    )                                               AS RetentionRatePct
FROM CustOrders;
GO


-- ============================================================
-- KPI 5: نرخ تخفیف
-- [FA] چه درصدی از درآمد بابت تخفیف از دست رفته
-- [EN] What percentage of revenue was lost to discounts
-- ============================================================
PRINT N'[KPI-5] Discount Rate';

SELECT
    SUM(SalesAmount)    AS GrossRevenue,
    SUM(DiscountAmount) AS TotalDiscounts,
    SUM(FinalAmount)    AS NetRevenue,
    ROUND(
        SUM(DiscountAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                   AS DiscountRatePct
FROM Analytics.vw_SalesDetail;
GO

/*
================================================================================
  ShopDW  |  Analytics — Business Insights  |  SQL Server 2019+
  File    : 07_Business_Insights.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] بینش‌های تجاری پیشرفته با Window Functions و CTE.
       این کوئری‌ها برای تصمیم‌گیری مدیریتی طراحی شده‌اند.
  [EN] Advanced business insights using Window Functions and CTEs.
       These queries are designed for management decision-making.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- INSIGHT 1: بهترین‌های هر بخش
-- [FA] برترین مشتری، محصول، دسته‌بندی، شعبه
-- [EN] Best performer per dimension
-- ============================================================
PRINT N'[1] Business Champions';

SELECT 'Best Customer'  AS Category, FullName   AS Name, SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail GROUP BY FullName
HAVING SUM(SalesAmount) = (SELECT MAX(T.S) FROM (SELECT SUM(SalesAmount) AS S FROM Analytics.vw_SalesDetail GROUP BY FullName) T)
UNION ALL
SELECT 'Best Product',    ProductName,  SUM(SalesAmount)
FROM Analytics.vw_SalesDetail GROUP BY ProductName
HAVING SUM(SalesAmount) = (SELECT MAX(T.S) FROM (SELECT SUM(SalesAmount) AS S FROM Analytics.vw_SalesDetail GROUP BY ProductName) T)
UNION ALL
SELECT 'Best Category',   CategoryName, SUM(SalesAmount)
FROM Analytics.vw_SalesDetail GROUP BY CategoryName
HAVING SUM(SalesAmount) = (SELECT MAX(T.S) FROM (SELECT SUM(SalesAmount) AS S FROM Analytics.vw_SalesDetail GROUP BY CategoryName) T)
UNION ALL
SELECT 'Best Branch',     BranchName,   SUM(SalesAmount)
FROM Analytics.vw_SalesDetail GROUP BY BranchName
HAVING SUM(SalesAmount) = (SELECT MAX(T.S) FROM (SELECT SUM(SalesAmount) AS S FROM Analytics.vw_SalesDetail GROUP BY BranchName) T);
GO


-- ============================================================
-- INSIGHT 2: ضعیف‌ترین محصولات
-- [FA] 10 محصول با کمترین فروش برای بررسی حذف یا بهبود
-- [EN] Bottom 10 products — candidates for removal or promotion
-- ============================================================
PRINT N'[2] Low Performing Products';

SELECT TOP 10
    ProductName,
    CategoryName,
    SUM(Qty)            AS UnitsSold,
    SUM(SalesAmount)    AS Revenue,
    SUM(ProfitAmount)   AS Profit
FROM Analytics.vw_SalesDetail
GROUP BY ProductName, CategoryName
ORDER BY Revenue ASC;
GO


-- ============================================================
-- INSIGHT 3: نشانگر Retention مشتری
-- [FA] مشتریانی که بیش از یک بار خرید کرده‌اند
-- [EN] Customers who have purchased more than once
-- ============================================================
PRINT N'[3] Customer Retention Indicator';

SELECT
    FullName,
    CustomerTier,
    COUNT(DISTINCT OrderID)     AS PurchaseCount,
    SUM(SalesAmount)            AS TotalSpent,
    MIN(FullDate)               AS FirstPurchaseDate,
    MAX(FullDate)               AS LastPurchaseDate,
    DATEDIFF(DAY,
        MIN(FullDate),
        MAX(FullDate))          AS DaysBetweenFirstAndLast
FROM Analytics.vw_SalesDetail
GROUP BY FullName, CustomerTier
HAVING COUNT(DISTINCT OrderID) > 1
ORDER BY PurchaseCount DESC;
GO


-- ============================================================
-- INSIGHT 4: تحلیل سودآوری محصول در مقابل حجم
-- [FA] Pareto Analysis: 80% سود از چه درصد محصولات می‌آید؟
-- [EN] Pareto Analysis: What % of products drive 80% of profit?
-- ============================================================
PRINT N'[4] Profit Pareto Analysis (80/20 Rule)';

WITH ProductProfit AS
(
    SELECT
        ProductName,
        SUM(ProfitAmount)   AS TotalProfit
    FROM Analytics.vw_SalesDetail
    GROUP BY ProductName
),
Ranked AS
(
    SELECT
        ProductName,
        TotalProfit,
        SUM(TotalProfit) OVER (ORDER BY TotalProfit DESC
            ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                            AS CumulativeProfit,
        SUM(TotalProfit) OVER ()
                            AS GrandTotalProfit,
        ROW_NUMBER() OVER (ORDER BY TotalProfit DESC)
                            AS Rank,
        COUNT(*) OVER ()    AS TotalProducts
    FROM ProductProfit
)
SELECT
    ProductName,
    TotalProfit,
    ROUND(CumulativeProfit * 100.0 / NULLIF(GrandTotalProfit, 0), 2) AS CumulativeProfitPct,
    Rank,
    TotalProducts,
    ROUND(Rank * 100.0 / NULLIF(TotalProducts, 0), 2)                AS ProductPct
FROM Ranked
WHERE CumulativeProfit * 100.0 / NULLIF(GrandTotalProfit, 0) <= 80
   OR Rank = 1
ORDER BY Rank;
GO


-- ============================================================
-- INSIGHT 5: رشد ماه به ماه (MoM) هر شعبه
-- [FA] کدام شعبه سریع‌تر رشد می‌کند؟
-- [EN] Which branch is growing fastest month over month?
-- ============================================================
PRINT N'[5] Month-over-Month Growth per Branch';

WITH BranchMonthly AS
(
    SELECT
        BranchName,
        Year,
        Month,
        SUM(SalesAmount)    AS Revenue
    FROM Analytics.vw_SalesDetail
    GROUP BY BranchName, Year, Month
)
SELECT
    BranchName,
    Year,
    Month,
    Revenue,
    LAG(Revenue) OVER (PARTITION BY BranchName ORDER BY Year, Month)
                        AS PrevMonthRevenue,
    ROUND(
        (Revenue - LAG(Revenue) OVER (PARTITION BY BranchName ORDER BY Year, Month))
        * 100.0
        / NULLIF(LAG(Revenue) OVER (PARTITION BY BranchName ORDER BY Year, Month), 0),
        2
    )                   AS MoMGrowthPct
FROM BranchMonthly
ORDER BY BranchName, Year, Month;
GO


-- ============================================================
-- INSIGHT 6: محصولاتی که فروش صعودی دارند
-- [FA] مقایسه فروش Q4 در مقابل Q1 برای هر محصول
-- [EN] Products trending upward (Q4 vs Q1 comparison)
-- ============================================================
PRINT N'[6] Product Sales Trend (Q1 vs Q4)';

WITH QuarterSales AS
(
    SELECT
        ProductName,
        Quarter,
        Year,
        SUM(SalesAmount) AS Revenue
    FROM Analytics.vw_SalesDetail
    GROUP BY ProductName, Quarter, Year
)
SELECT
    q1.ProductName,
    q1.Year,
    q1.Revenue          AS Q1_Revenue,
    q4.Revenue          AS Q4_Revenue,
    ROUND(
        (q4.Revenue - q1.Revenue) * 100.0
        / NULLIF(q1.Revenue, 0),
        2
    )                   AS GrowthQ1_to_Q4_Pct
FROM QuarterSales q1
INNER JOIN QuarterSales q4
    ON  q1.ProductName   = q4.ProductName
    AND q1.Year    = q4.Year
    AND q1.Quarter = 1
    AND q4.Quarter = 4
ORDER BY GrowthQ1_to_Q4_Pct DESC;
GO

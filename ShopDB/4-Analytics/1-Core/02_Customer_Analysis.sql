/*
================================================================================
  ShopDW  |  Analytics — Customer Analysis  |  SQL Server 2019+
  File    : 02_Customer_Analysis.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل رفتار و بخش‌بندی مشتریان.
  [EN] Customer behavior analysis and segmentation.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- ANALYSIS 1: 20 مشتری برتر بر اساس خرید
-- [FA] با رتبه‌بندی و سهم از کل فروش
-- [EN] Top 20 customers by purchase with rank and revenue share
-- ============================================================
PRINT N'[1] Top 20 Customers';

SELECT TOP 20
    ROW_NUMBER() OVER (ORDER BY SUM(SalesAmount) DESC) AS Rank,
    FullName,
    CustomerTier,
    COUNT(DISTINCT OrderID)     AS TotalOrders,
    SUM(Qty)                    AS TotalItems,
    SUM(SalesAmount)            AS TotalPurchase,
    SUM(ProfitAmount)           AS ProfitContribution,
    ROUND(
        SUM(SalesAmount) * 100.0
        / SUM(SUM(SalesAmount)) OVER (),
        2
    )                           AS RevenueSharePct
FROM Analytics.vw_SalesDetail
GROUP BY FullName, CustomerTier
ORDER BY TotalPurchase DESC;
GO


-- ============================================================
-- ANALYSIS 2: بخش‌بندی مشتری (RFM-Lite)
-- [FA] تقسیم مشتریان به گروه‌های VIP / Gold / Silver / Regular
--      بر اساس مجموع خرید
-- [EN] Customer segmentation based on total purchase amount
-- ============================================================
PRINT N'[2] Customer Segmentation';

WITH CustomerTotals AS
(
    SELECT
        CustomerID,
        FullName,
        SUM(SalesAmount)            AS TotalSpent,
        COUNT(DISTINCT OrderID)     AS OrderCount
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID, FullName
)
SELECT
    CASE
        WHEN TotalSpent >= 50000000 THEN 'Platinum'
        WHEN TotalSpent >= 20000000 THEN 'VIP'
        WHEN TotalSpent >= 10000000 THEN 'Gold'
        WHEN TotalSpent >= 5000000  THEN 'Silver'
        ELSE 'Regular'
    END                             AS Segment,
    COUNT(*)                        AS CustomerCount,
    SUM(TotalSpent)                 AS SegmentRevenue,
    ROUND(AVG(TotalSpent), 0)       AS AvgSpendPerCustomer,
    ROUND(AVG(CAST(OrderCount AS FLOAT)), 1) AS AvgOrdersPerCustomer
FROM CustomerTotals
GROUP BY
    CASE
        WHEN TotalSpent >= 50000000 THEN 'Platinum'
        WHEN TotalSpent >= 20000000 THEN 'VIP'
        WHEN TotalSpent >= 10000000 THEN 'Gold'
        WHEN TotalSpent >= 5000000  THEN 'Silver'
        ELSE 'Regular'
    END
ORDER BY AvgSpendPerCustomer DESC;
GO


-- ============================================================
-- ANALYSIS 3: فرکانس خرید مشتریان
-- [FA] چه تعداد مشتری فقط یک بار خرید کرده‌اند؟
-- [EN] Purchase frequency distribution
-- ============================================================
PRINT N'[3] Customer Purchase Frequency';

WITH Frequency AS
(
    SELECT
        FullName,
        COUNT(DISTINCT OrderID) AS PurchaseCount
    FROM Analytics.vw_SalesDetail
    GROUP BY FullName
)
SELECT
    CASE
        WHEN PurchaseCount = 1  THEN '1 - One-Time Buyer'
        WHEN PurchaseCount <= 3 THEN '2-3 - Occasional'
        WHEN PurchaseCount <= 10 THEN '4-10 - Regular'
        ELSE '10+ - Loyal'
    END                         AS FrequencyBucket,
    COUNT(*)                    AS CustomerCount,
    MIN(PurchaseCount)          AS MinOrders,
    MAX(PurchaseCount)          AS MaxOrders,
    ROUND(AVG(CAST(PurchaseCount AS FLOAT)), 1) AS AvgOrders
FROM Frequency
GROUP BY
    CASE
        WHEN PurchaseCount = 1  THEN '1 - One-Time Buyer'
        WHEN PurchaseCount <= 3 THEN '2-3 - Occasional'
        WHEN PurchaseCount <= 10 THEN '4-10 - Regular'
        ELSE '10+ - Loyal'
    END
ORDER BY FrequencyBucket;
GO


-- ============================================================
-- ANALYSIS 4: بهترین مشتریان از نظر سود
-- [FA] کدام مشتریان بیشترین سود را ایجاد کرده‌اند
-- [EN] Customers with the highest profit contribution
-- ============================================================
PRINT N'[4] Top Customers by Profit';

SELECT TOP 10
    FullName,
    CustomerTier,
    SUM(SalesAmount)    AS TotalPurchase,
    SUM(ProfitAmount)   AS ProfitContribution,
    ROUND(
        SUM(ProfitAmount) * 100.0
        / NULLIF(SUM(SalesAmount), 0),
        2
    )                   AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY FullName, CustomerTier
ORDER BY ProfitContribution DESC;
GO


-- ============================================================
-- ANALYSIS 5: تحلیل مشتریان به تفکیک شهر
-- [FA] کدام شهرها بیشترین مشتری و درآمد دارند
-- [EN] Customer and revenue distribution by city
-- ============================================================
PRINT N'[5] Customer Distribution by City';

SELECT
    CustomerCity,
    COUNT(DISTINCT CustomerID)  AS UniqueCustomers,
    COUNT(DISTINCT OrderID)     AS TotalOrders,
    SUM(SalesAmount)            AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY CustomerCity
ORDER BY Revenue DESC;
GO

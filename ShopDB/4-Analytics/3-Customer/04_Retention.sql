/*
================================================================================
  ShopDW | Analytics - Retention Analysis | SQL Server 2019+
  File    : 04_Retention.sql
  Layer   : 4-Analytics / 3-Customer
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] محاسبه نرخ بازگشت مشتری (Retention Rate) به تفکیک ماه.
  [EN] Calculates monthly customer retention rate.
================================================================================
*/

USE ShopDW;
GO

WITH MonthlyCustomers AS
(
    SELECT DISTINCT
        CustomerID,
        DATEFROMPARTS(Year, Month, 1) AS ActivityMonth
    FROM Analytics.vw_SalesDetail
),
RetentionCalc AS
(
    SELECT
        curr.ActivityMonth,
        COUNT(DISTINCT curr.CustomerID)                                       AS TotalCustomers,
        COUNT(DISTINCT prev.CustomerID)                                       AS RetainedFromPrevMonth
    FROM MonthlyCustomers curr
    LEFT JOIN MonthlyCustomers prev
        ON curr.CustomerID = prev.CustomerID
       AND prev.ActivityMonth = DATEADD(MONTH, -1, curr.ActivityMonth)
    GROUP BY curr.ActivityMonth
)
SELECT
    ActivityMonth,
    TotalCustomers,
    RetainedFromPrevMonth,
    ROUND(RetainedFromPrevMonth * 100.0 / NULLIF(TotalCustomers, 0), 2) AS RetentionRatePct
FROM RetentionCalc
ORDER BY ActivityMonth;
GO

-- [FA] نرخ کلی بازگشت: درصد مشتریانی که بیش از یک سفارش داشته‌اند
-- [EN] Overall retention: % of customers with more than one order
SELECT
    COUNT(*)                                                      AS TotalCustomers,
    SUM(CASE WHEN OrderCount > 1 THEN 1 ELSE 0 END)               AS ReturningCustomers,
    ROUND(SUM(CASE WHEN OrderCount > 1 THEN 1 ELSE 0 END) * 100.0
        / NULLIF(COUNT(*), 0), 2)                                 AS OverallRetentionRatePct
FROM
(
    SELECT CustomerID, COUNT(DISTINCT OrderID) AS OrderCount
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID
) x;
GO

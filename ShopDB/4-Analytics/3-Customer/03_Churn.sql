/*
================================================================================
  ShopDW | Analytics - Churn Analysis | SQL Server 2019+
  File    : 03_Churn.sql
  Layer   : 4-Analytics / 3-Customer
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] شناسایی مشتریانی که در معرض خطر از دست رفتن (Churn) هستند —
       کسانی که بیش از ۶۰ روز است خریدی نداشته‌اند.
  [EN] Identifies customers at risk of churning - those who haven't
       purchased in more than 60 days.
================================================================================
*/

USE ShopDW;
GO

WITH CustomerLastPurchase AS
(
    SELECT
        CustomerID,
        FullName,
        MAX(FullDate)               AS LastPurchaseDate,
        COUNT(DISTINCT OrderID)     AS TotalOrders,
        SUM(SalesAmount)            AS TotalSpent
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID, FullName
)
SELECT
    CustomerID,
    FullName,
    LastPurchaseDate,
    DATEDIFF(DAY, LastPurchaseDate, GETDATE()) AS DaysSinceLastPurchase,
    TotalOrders,
    TotalSpent,
    CASE
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 90 THEN N'Churned'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 60 THEN N'At Risk'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 30 THEN N'Cooling Down'
        ELSE N'Active'
    END AS ChurnStatus
FROM CustomerLastPurchase
ORDER BY DaysSinceLastPurchase DESC;
GO

-- [FA] خلاصه تعداد مشتری در هر وضعیت Churn
-- [EN] Summary count of customers per churn status
WITH CustomerLastPurchase AS
(
    SELECT
        CustomerID,
        MAX(FullDate) AS LastPurchaseDate
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID
)
SELECT
    CASE
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 90 THEN N'Churned'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 60 THEN N'At Risk'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 30 THEN N'Cooling Down'
        ELSE N'Active'
    END                     AS ChurnStatus,
    COUNT(*)                AS CustomerCount
FROM CustomerLastPurchase
GROUP BY
    CASE
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 90 THEN N'Churned'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 60 THEN N'At Risk'
        WHEN DATEDIFF(DAY, LastPurchaseDate, GETDATE()) > 30 THEN N'Cooling Down'
        ELSE N'Active'
    END;
GO

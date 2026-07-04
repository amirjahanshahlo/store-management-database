/*
================================================================================
  ShopDW | Analytics View | SQL Server 2019+
  File    : 03_vw_CustomerKPIs.sql
  Layer   : 4-Analytics / 5-Views
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] KPI های مشتری برای تحلیل رفتار خرید و وضعیت Active/At Risk/Churned.
       اصلاح‌شده: Schema dbo -> Analytics، Dwh. اضافه شد، F.Quantity -> F.Qty.
  [EN] Customer KPIs for purchase behavior and Active/At Risk/Churned status.
       Fixed: schema dbo -> Analytics, Dwh. prefix added, F.Quantity -> F.Qty.
================================================================================
*/

USE ShopDW;
GO

CREATE OR ALTER VIEW Analytics.vw_CustomerKPIs
AS
SELECT
    C.CustomerKey, C.CustomerID, C.FullName, C.City,

    COUNT(DISTINCT F.SalesKey)      AS TotalOrders,
    SUM(F.SalesAmount)               AS TotalSales,
    AVG(F.SalesAmount)               AS AvgOrderValue,
    MAX(F.SalesAmount)               AS MaxOrderValue,
    MIN(F.SalesAmount)               AS MinOrderValue,
    SUM(F.Qty)                       AS TotalItemsPurchased,
    MAX(D.FullDate)                  AS LastPurchaseDate,
    MIN(D.FullDate)                  AS FirstPurchaseDate,
    DATEDIFF(DAY, MAX(D.FullDate), GETDATE()) AS DaysSinceLastPurchase,

    CASE
        WHEN DATEDIFF(DAY, MAX(D.FullDate), GETDATE()) <= 30           THEN N'Active'
        WHEN DATEDIFF(DAY, MAX(D.FullDate), GETDATE()) BETWEEN 31 AND 90 THEN N'At Risk'
        ELSE N'Churned'
    END AS CustomerStatus

FROM Dwh.FactSales   AS F
INNER JOIN Dwh.DimCustomer AS C ON F.CustomerKey = C.CustomerKey
INNER JOIN Dwh.DimDate     AS D ON F.DateKey     = D.DateKey
WHERE C.IsCurrent = 1
GROUP BY
    C.CustomerKey, C.CustomerID, C.FullName, C.City;
GO

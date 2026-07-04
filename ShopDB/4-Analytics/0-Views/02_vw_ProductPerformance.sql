/*
================================================================================
  ShopDW | Analytics View | SQL Server 2019+
  File    : 02_vw_ProductPerformance.sql
  Layer   : 4-Analytics / 5-Views
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل عملکرد محصولات با رتبه‌بندی Best Seller / Low Performer.
       اصلاح‌شده: Schema dbo -> Analytics، Dwh. اضافه شد،
       P.BrandName -> P.Brand، F.Quantity -> F.Qty.
  [EN] Product performance analysis with Best Seller / Low Performer rating.
       Fixed: schema dbo -> Analytics, Dwh. prefix added,
       P.BrandName -> P.Brand, F.Quantity -> F.Qty.
================================================================================
*/

USE ShopDW;
GO

CREATE OR ALTER VIEW Analytics.vw_ProductPerformance
AS
SELECT
    P.ProductKey, P.ProductID, P.ProductName, P.CategoryName, P.Brand AS BrandName,

    COUNT(DISTINCT F.SalesKey)     AS TotalOrders,
    SUM(F.Qty)                     AS TotalQuantitySold,
    SUM(F.SalesAmount)              AS TotalSales,
    SUM(F.ProfitAmount)             AS TotalProfit,
    AVG(F.SalesAmount)              AS AvgSalesPerOrder,
    AVG(F.Qty * 1.0)                AS AvgQuantityPerOrder,
    MAX(F.SalesAmount)              AS MaxSingleOrderSale,
    MIN(F.SalesAmount)              AS MinSingleOrderSale,
    MAX(D.FullDate)                 AS LastSaleDate,
    MIN(D.FullDate)                 AS FirstSaleDate,
    DATEDIFF(DAY, MAX(D.FullDate), GETDATE()) AS DaysSinceLastSale,

    CASE
        WHEN SUM(F.Qty) >= 1000               THEN N'Best Seller'
        WHEN SUM(F.Qty) BETWEEN 300 AND 999   THEN N'Good Performer'
        WHEN SUM(F.Qty) BETWEEN 50  AND 299   THEN N'Average Performer'
        ELSE N'Low Performer'
    END AS ProductPerformanceStatus

FROM Dwh.FactSales  AS F
INNER JOIN Dwh.DimProduct AS P ON F.ProductKey = P.ProductKey
INNER JOIN Dwh.DimDate    AS D ON F.DateKey    = D.DateKey
WHERE P.IsCurrent = 1
GROUP BY
    P.ProductKey, P.ProductID, P.ProductName, P.CategoryName, P.Brand;
GO

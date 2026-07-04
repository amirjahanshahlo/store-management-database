/*
================================================================================
  ShopDW | Analytics View | SQL Server 2019+
  File    : 01_vw_SalesSummary.sql
  Layer   : 4-Analytics / 5-Views
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] خلاصه فروش روزانه به تفکیک شعبه برای داشبورد مدیریتی.
       اصلاح‌شده: Schema از dbo به Analytics، نام جدول‌ها با پیشوند Dwh.,
       F.Quantity -> F.Qty, F.TotalAmount (ناموجود) -> F.FinalAmount.
  [EN] Daily sales summary by branch for management dashboards.
       Fixed: schema dbo -> Analytics, table names prefixed with Dwh.,
       F.Quantity -> F.Qty, F.TotalAmount (didn't exist) -> F.FinalAmount.
================================================================================
*/

USE ShopDW;
GO

CREATE OR ALTER VIEW Analytics.vw_SalesSummary
AS
SELECT
    D.DateKey, D.FullDate, D.Day, D.Month, D.MonthName, D.Quarter, D.Year,
    B.BranchKey, B.BranchID, B.BranchName, B.City AS BranchCity,

    COUNT(DISTINCT F.SalesKey)     AS TotalOrders,
    COUNT(DISTINCT F.CustomerKey)  AS UniqueCustomers,
    COUNT(DISTINCT F.ProductKey)   AS UniqueProducts,
    SUM(F.Qty)                     AS TotalQuantitySold,
    SUM(F.SalesAmount)             AS TotalSales,
    SUM(F.FinalAmount)             AS TotalNetRevenue,
    SUM(F.ProfitAmount)            AS TotalProfit,

    AVG(F.SalesAmount)             AS AvgOrderValue,
    AVG(F.Qty * 1.0)               AS AvgItemsPerSale,

    CASE
        WHEN SUM(F.SalesAmount) = 0 THEN 0
        ELSE ROUND((SUM(F.ProfitAmount) * 100.0) / SUM(F.SalesAmount), 2)
    END AS ProfitMarginPercent

FROM Dwh.FactSales AS F
INNER JOIN Dwh.DimDate   AS D ON F.DateKey   = D.DateKey
INNER JOIN Dwh.DimBranch AS B ON F.BranchKey = B.BranchKey
WHERE B.IsCurrent = 1
GROUP BY
    D.DateKey, D.FullDate, D.Day, D.Month, D.MonthName, D.Quarter, D.Year,
    B.BranchKey, B.BranchID, B.BranchName, B.City;
GO

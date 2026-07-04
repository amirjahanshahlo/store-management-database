/*
================================================================================
  ShopDW | Analytics - Customer Lifetime Value | SQL Server 2019+
  File    : 05_CLV.sql
  Layer   : 4-Analytics / 3-Customer
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] محاسبه ارزش طول عمر مشتری (CLV) بر اساس مجموع خرید تاکنون و
       پیش‌بینی ساده ارزش سالانه.
  [EN] Calculates Customer Lifetime Value based on total spend to date
       and a simple annualized value projection.
================================================================================
*/

USE ShopDW;
GO

WITH CustomerStats AS
(
    SELECT
        CustomerID,
        FullName,
        MIN(FullDate)               AS FirstPurchaseDate,
        MAX(FullDate)               AS LastPurchaseDate,
        COUNT(DISTINCT OrderID)     AS TotalOrders,
        SUM(SalesAmount)            AS TotalRevenue,
        SUM(ProfitAmount)           AS TotalProfit
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID, FullName
)
SELECT
    CustomerID,
    FullName,
    FirstPurchaseDate,
    LastPurchaseDate,
    DATEDIFF(DAY, FirstPurchaseDate, LastPurchaseDate) + 1     AS CustomerLifespanDays,
    TotalOrders,
    TotalRevenue,
    TotalProfit,
    ROUND(TotalRevenue / NULLIF(TotalOrders, 0), 2)            AS AvgOrderValue,

    -- [FA] CLV ساده: ارزش سالانه پیش‌بینی‌شده بر اساس نرخ روزانه فعلی
    -- [EN] Simple CLV: projected annual value based on current daily rate
    ROUND(
        TotalRevenue
        / NULLIF(DATEDIFF(DAY, FirstPurchaseDate, LastPurchaseDate) + 1, 0)
        * 365,
    2)                                                          AS ProjectedAnnualCLV

FROM CustomerStats
ORDER BY TotalRevenue DESC;
GO

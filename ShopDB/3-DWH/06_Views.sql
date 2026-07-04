/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 06_Views.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] View های تحلیلی روی Data Warehouse برای استفاده مستقیم در Power BI.
       این View ها در Schema Analytics قرار می‌گیرند (نه dbo) تا واضح
       باشد که این‌ها خروجی گزارشی هستند، نه جداول خام.
       نکته اصلاح‌شده: ستون برند در DimProduct واقعاً Brand نام دارد
       (در نسخه قبلی پروژه به اشتباه BrandName فراخوانی می‌شد).
  [EN] Analytical views on the Data Warehouse for direct use in Power BI.
       Placed in the Analytics schema (not dbo) to make clear these are
       reporting outputs, not raw tables.
       Fixed: the brand column in DimProduct is actually named Brand
       (the previous project version incorrectly referenced it as BrandName).
--------------------------------------------------------------------------------
  [FA] View ها:
  [EN] Views:
    Analytics.vw_SalesDetail        - [FA] جزئیات کامل فروش (اصلی‌ترین View)
    Analytics.vw_MonthlySales       - [FA] فروش ماهانه
    Analytics.vw_ProductSales       - [FA] عملکرد محصولات
    Analytics.vw_BranchPerformance  - [FA] عملکرد شعب
    Analytics.vw_TopCustomers       - [FA] مشتریان برتر
    Analytics.vw_ReturnsDetail      - [FA] جزئیات مرجوعی (جدید)
================================================================================
*/

USE ShopDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Analytics')
    EXEC('CREATE SCHEMA Analytics');
GO

-- ============================================================
-- VIEW 1: Analytics.vw_SalesDetail
-- [FA] جزئیات کامل فروش — اصلی‌ترین View؛ همه View های دیگر از این مشتق می‌شوند
-- [EN] Full sales detail — the primary view; all others derive from it
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_SalesDetail
AS
SELECT
    f.SalesKey,

    d.DateKey, d.FullDate, d.Day, d.Month, d.MonthName,
    d.Quarter, d.Year, d.DayOfWeek, d.IsWeekend,

    c.CustomerID, c.FullName, c.City AS CustomerCity, c.CustomerTier, c.CustomerType,

    p.ProductID, p.ProductName, p.CategoryName, p.Brand AS BrandName,

    b.BranchID, b.BranchName, b.City AS BranchCity,

    f.OrderID, f.OrderItemID,

    f.Qty, f.UnitPrice, f.CostPrice, f.DiscountAmount,
    f.SalesAmount, f.TaxAmount, f.ShippingCost, f.FinalAmount, f.ProfitAmount

FROM Dwh.FactSales      f
INNER JOIN Dwh.DimDate      d ON f.DateKey     = d.DateKey
INNER JOIN Dwh.DimCustomer  c ON f.CustomerKey = c.CustomerKey
INNER JOIN Dwh.DimProduct   p ON f.ProductKey  = p.ProductKey
INNER JOIN Dwh.DimBranch    b ON f.BranchKey   = b.BranchKey
WHERE c.IsCurrent = 1
  AND p.IsCurrent = 1
  AND b.IsCurrent = 1;
GO

-- ============================================================
-- VIEW 2: Analytics.vw_MonthlySales
-- [FA] خلاصه فروش ماهانه با حاشیه سود
-- [EN] Monthly sales summary with profit margin
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_MonthlySales
AS
SELECT
    Year, Month, MonthName, Quarter,
    SUM(Qty)            AS TotalQty,
    SUM(SalesAmount)    AS TotalSales,
    SUM(DiscountAmount) AS TotalDiscount,
    SUM(FinalAmount)    AS TotalRevenue,
    SUM(ProfitAmount)   AS TotalProfit,
    ROUND(SUM(ProfitAmount) * 100.0 / NULLIF(SUM(SalesAmount), 0), 2) AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY Year, Month, MonthName, Quarter;
GO

-- ============================================================
-- VIEW 3: Analytics.vw_ProductSales
-- [FA] عملکرد هر محصول
-- [EN] Performance per product
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_ProductSales
AS
SELECT
    ProductID, ProductName, CategoryName, BrandName,
    SUM(Qty)                 AS TotalQtySold,
    SUM(SalesAmount)         AS TotalSales,
    SUM(ProfitAmount)        AS TotalProfit,
    COUNT(DISTINCT OrderID)  AS TotalOrders,
    ROUND(SUM(ProfitAmount) * 100.0 / NULLIF(SUM(SalesAmount), 0), 2) AS ProfitMarginPct
FROM Analytics.vw_SalesDetail
GROUP BY ProductID, ProductName, CategoryName, BrandName;
GO

-- ============================================================
-- VIEW 4: Analytics.vw_BranchPerformance
-- [FA] عملکرد هر شعبه با سهم درصد از کل فروش
-- [EN] Performance per branch with revenue share percentage
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_BranchPerformance
AS
SELECT
    BranchID, BranchName, BranchCity,
    SUM(Qty)                    AS TotalQtySold,
    SUM(SalesAmount)            AS TotalSales,
    SUM(ProfitAmount)           AS TotalProfit,
    COUNT(DISTINCT OrderID)     AS TotalOrders,
    COUNT(DISTINCT CustomerID)  AS UniqueCustomers,
    ROUND(SUM(SalesAmount) * 100.0 / SUM(SUM(SalesAmount)) OVER (), 2) AS RevenueSharePct
FROM Analytics.vw_SalesDetail
GROUP BY BranchID, BranchName, BranchCity;
GO

-- ============================================================
-- VIEW 5: Analytics.vw_TopCustomers
-- [FA] رتبه‌بندی و بخش‌بندی مشتریان بر اساس مجموع خرید
-- [EN] Customer ranking and segmentation by total purchase
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_TopCustomers
AS
SELECT
    CustomerID, FullName, CustomerTier, CustomerCity,
    COUNT(DISTINCT OrderID)    AS TotalOrders,
    SUM(Qty)                   AS TotalItemsBought,
    SUM(SalesAmount)           AS TotalPurchase,
    SUM(ProfitAmount)          AS ProfitContribution,
    AVG(FinalAmount)           AS AvgOrderValue,
    CASE
        WHEN SUM(SalesAmount) >= 50000000 THEN N'Platinum'
        WHEN SUM(SalesAmount) >= 20000000 THEN N'VIP'
        WHEN SUM(SalesAmount) >= 10000000 THEN N'Gold'
        WHEN SUM(SalesAmount) >= 5000000  THEN N'Silver'
        ELSE N'Regular'
    END                         AS PurchaseSegment
FROM Analytics.vw_SalesDetail
GROUP BY CustomerID, FullName, CustomerTier, CustomerCity;
GO

-- ============================================================
-- VIEW 6: Analytics.vw_ReturnsDetail
-- [FA] جزئیات کامل مرجوعی — برای تحلیل نرخ مرجوعی (View جدید)
-- [EN] Full returns detail — for return-rate analysis (new view)
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_ReturnsDetail
AS
SELECT
    r.ReturnFactKey,
    d.FullDate, d.Year, d.Month, d.MonthName,
    c.CustomerID, c.FullName,
    p.ProductID, p.ProductName, p.CategoryName,
    b.BranchID, b.BranchName,
    r.ReturnID, r.OrderID,
    r.Qty, r.RefundAmount, r.Reason
FROM Dwh.FactReturns    r
INNER JOIN Dwh.DimDate     d ON r.DateKey     = d.DateKey
INNER JOIN Dwh.DimCustomer c ON r.CustomerKey = c.CustomerKey
INNER JOIN Dwh.DimProduct  p ON r.ProductKey  = p.ProductKey
INNER JOIN Dwh.DimBranch   b ON r.BranchKey   = b.BranchKey;
GO

PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDW v5.0 - All analytical views created.';
PRINT N'  Analytics.vw_SalesDetail, vw_MonthlySales, vw_ProductSales';
PRINT N'  Analytics.vw_BranchPerformance, vw_TopCustomers, vw_ReturnsDetail';
PRINT N'============================================================';
GO

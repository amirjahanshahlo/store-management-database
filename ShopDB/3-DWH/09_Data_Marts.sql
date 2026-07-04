/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 09_Data_Marts.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Data Mart ها: جداول تجمیعی از پیش محاسبه‌شده برای گزارش‌های سریع
       که نیازی به JOIN زدن مستقیم Fact/Dimension ندارند.
       اصلاحات نسبت به نسخه قبل:
         - DP.Stock_Quantity وجود نداشت؛ به QuantityOnHand اصلاح شد
         - DP.MinStockLevel در DimProduct وجود نداشت؛ حذف و با
           محاسبه ساده ReorderLevel جایگزین شد
         - EXEC مستقیم Procedure از این فایل حذف شد (وظیفه Orchestration است)
  [EN] Data Marts: pre-aggregated tables for fast reporting that avoid
       direct Fact/Dimension joins.
       Fixes vs previous version:
         - DP.Stock_Quantity didn't exist; corrected to QuantityOnHand
         - DP.MinStockLevel didn't exist in DimProduct; removed and
           replaced with a simple computed ReorderLevel
         - Direct EXEC of the load procedure removed from this file
           (that's Orchestration's responsibility)
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- TABLE: mart.SalesMart
-- [FA] فروش روزانه تجمیعی به تفکیک مشتری و محصول
-- [EN] Daily aggregated sales by customer and product
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'SalesMart' AND schema_id = SCHEMA_ID('mart'))
BEGIN
    CREATE TABLE mart.SalesMart
    (
        SalesDate       DATE,
        CustomerName    NVARCHAR(200),
        ProductName     NVARCHAR(200),
        CompanyName     NVARCHAR(200),
        TotalQuantity   INT,
        TotalSales      BIGINT
    );
END
GO

CREATE OR ALTER PROCEDURE mart.usp_LoadSalesMart
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE mart.SalesMart;

    INSERT INTO mart.SalesMart (SalesDate, CustomerName, ProductName, CompanyName, TotalQuantity, TotalSales)
    SELECT
        d.FullDate,
        c.FullName,
        p.ProductName,
        p.CompanyName,
        SUM(f.Qty)          AS TotalQuantity,
        SUM(f.SalesAmount)  AS TotalSales
    FROM Dwh.FactSales f
    INNER JOIN Dwh.DimDate     d ON f.DateKey     = d.DateKey
    INNER JOIN Dwh.DimCustomer c ON f.CustomerKey = c.CustomerKey
    INNER JOIN Dwh.DimProduct  p ON f.ProductKey  = p.ProductKey
    GROUP BY d.FullDate, c.FullName, p.ProductName, p.CompanyName;

    PRINT N'[OK] SalesMart loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
END;
GO

-- ============================================================
-- TABLE: mart.CustomerMart
-- [FA] خلاصه رفتار مشتری برای گزارش سریع
-- [EN] Customer behavior summary for fast reporting
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'CustomerMart' AND schema_id = SCHEMA_ID('mart'))
BEGIN
    CREATE TABLE mart.CustomerMart
    (
        CustomerName        NVARCHAR(200),
        City                NVARCHAR(100),
        TotalOrders         INT,
        TotalRevenue        BIGINT,
        LastPurchaseDate    DATE
    );
END
GO

CREATE OR ALTER PROCEDURE mart.usp_LoadCustomerMart
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE mart.CustomerMart;

    INSERT INTO mart.CustomerMart (CustomerName, City, TotalOrders, TotalRevenue, LastPurchaseDate)
    SELECT
        c.FullName,
        c.City,
        COUNT(DISTINCT f.OrderID)   AS TotalOrders,
        SUM(f.SalesAmount)          AS TotalRevenue,
        MAX(d.FullDate)             AS LastPurchaseDate
    FROM Dwh.FactSales f
    INNER JOIN Dwh.DimCustomer c ON f.CustomerKey = c.CustomerKey
    INNER JOIN Dwh.DimDate     d ON f.DateKey     = d.DateKey
    GROUP BY c.FullName, c.City;

    PRINT N'[OK] CustomerMart loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
END;
GO

-- ============================================================
-- TABLE: mart.InventoryMart
-- [FA] موجودی فعلی محصولات با محاسبه نقطه سفارش مجدد
--      نکته: چون DimProduct ستون MinStockLevel ندارد، ReorderLevel
--      را با یک قاعده ساده محاسبه می‌کنیم: ۲۰٪ موجودی فعلی، حداقل ۵.
-- [EN] Current product stock with a computed reorder point
--      Note: since DimProduct has no MinStockLevel column, ReorderLevel
--      is computed with a simple rule: 20% of current stock, minimum 5.
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'InventoryMart' AND schema_id = SCHEMA_ID('mart'))
BEGIN
    CREATE TABLE mart.InventoryMart
    (
        ProductName     NVARCHAR(200),
        CompanyName     NVARCHAR(200),
        StockQuantity   INT,
        ReorderLevel    INT
    );
END
GO

CREATE OR ALTER PROCEDURE mart.usp_LoadInventoryMart
AS
BEGIN
    SET NOCOUNT ON;

    TRUNCATE TABLE mart.InventoryMart;

    INSERT INTO mart.InventoryMart (ProductName, CompanyName, StockQuantity, ReorderLevel)
    SELECT
        p.ProductName,
        p.CompanyName,
        p.QuantityOnHand,
        CASE
            WHEN p.QuantityOnHand IS NULL THEN 5
            WHEN CAST(p.QuantityOnHand * 0.2 AS INT) < 5 THEN 5
            ELSE CAST(p.QuantityOnHand * 0.2 AS INT)
        END AS ReorderLevel
    FROM Dwh.DimProduct p
    WHERE p.IsCurrent = 1;

    PRINT N'[OK] InventoryMart loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
END;
GO

-- ============================================================
-- PROC: mart.usp_LoadAllMarts
-- [FA] اجرای ترتیبی همه Mart ها — این Procedure از Orchestration
--      فراخوانی می‌شود (نه مستقیماً در این فایل تعریف اشیاء)
-- [EN] Sequential execution of all marts — called from Orchestration
--      (not directly executed in this object-definition file)
-- ============================================================
CREATE OR ALTER PROCEDURE mart.usp_LoadAllMarts
AS
BEGIN
    SET NOCOUNT ON;
    EXEC mart.usp_LoadSalesMart;
    EXEC mart.usp_LoadCustomerMart;
    EXEC mart.usp_LoadInventoryMart;
    PRINT N'[OK] All marts loaded.';
END;
GO

PRINT N'[SUCCESS] ShopDW v5.0 - Data Marts ready: SalesMart, CustomerMart, InventoryMart.';
PRINT N'  Run mart.usp_LoadAllMarts manually or via the Orchestration job to populate them.';
GO

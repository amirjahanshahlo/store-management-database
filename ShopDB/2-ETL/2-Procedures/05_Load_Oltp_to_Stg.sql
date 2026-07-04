/*
================================================================================
  ShopDB | ETL Procedures | SQL Server 2019+
  File    : 01_Load_Oltp_to_Stg.sql
  Layer   : 2-ETL / 2-Procedures
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] انتقال داده خام از جداول OLTP به لایه Staging (همگی داخل ShopDB).

       اصلاحات بحرانی نسبت به نسخه قبلی پروژه:
         1. TRUNCATE روی نام جدول اشتباه (stg.OrderItems, stg.Orders) که
            اصلاً وجود نداشت، به نام صحیح (Stg.Stg_OrderItems, Stg.Stg_Orders) تغییر کرد.
         2. Procedure بارگذاری Stg_Orders که فقط DiscountAmount را منتقل
            می‌کرد، اکنون تمام ستون‌های مالی (SubTotalAmount, TaxAmount,
            ShippingCost, FinalAmount) و BranchID/BranchName را منتقل می‌کند.
         3. Procedure بارگذاری Stg_FactSales که در دیتابیس اشتباه
            (USE SHOPDW) تعریف شده بود و به جدول ساختگی
            "Dwh.load_oltp_to_stg_FactSales" ارجاع می‌داد، کاملاً
            بازنویسی شد تا در ShopDB کار کند و Stg.Stg_FactSales واقعی را پر کند.
         4. تمام نام Procedure ها به الگوی یکدست Stg.usp_LoadStg_<Entity>
            تبدیل شدند (نسخه قبلی الگوهای مختلط dbo.load_oltp_to_stg_X
            و dbo.Load_STG_X داشت).
         5. یک SELECT بدون استفاده (احتمالاً Debug فراموش‌شده) حذف شد.
         6. Procedure جدید برای Stg_Branches اضافه شد (در نسخه قبلی
            اصلاً وجود نداشت).
  [EN] Transfers raw data from OLTP tables into the Staging layer
       (all inside ShopDB).

       Critical fixes vs the previous project version:
         1. TRUNCATE on the wrong table names (stg.OrderItems, stg.Orders),
            which never existed, fixed to the correct names
            (Stg.Stg_OrderItems, Stg.Stg_Orders).
         2. The Stg_Orders load procedure, which only carried DiscountAmount,
            now carries all financial columns (SubTotalAmount, TaxAmount,
            ShippingCost, FinalAmount) plus BranchID/BranchName.
         3. The Stg_FactSales load procedure, which was defined in the
            wrong database (USE SHOPDW) and referenced a fictitious table
            "Dwh.load_oltp_to_stg_FactSales", was fully rewritten to run
            in ShopDB and populate the real Stg.Stg_FactSales.
         4. All procedure names standardized to Stg.usp_LoadStg_<Entity>
            (previous version mixed dbo.load_oltp_to_stg_X and
            dbo.Load_STG_X patterns).
         5. A leftover unused SELECT (likely forgotten debug code) removed.
         6. New procedure added for Stg_Branches (didn't exist before).
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_Customer
-- [FA] انتقال مشتریان از Crm.Customers به Stg.Stg_Customers
-- [EN] Transfer customers from Crm.Customers to Stg.Stg_Customers
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_Customer
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_Customers
        (
            CustomerID, FirstName, LastName, NationalCode, CustomerType,
            City, StateProvince, AddressLine1, BirthDate, Email, PhoneNumber,
            LoyaltyPoints, CustomerTier, IsActive, CreatedAt, ETL_BatchID
        )
        SELECT
            c.CustomerID, c.FirstName, c.LastName, c.NationalCode, c.CustomerType,
            a.City, a.StateProvince, a.AddressLine1, c.BirthDate, c.Email, c.PhoneNumber,
            c.LoyaltyPoints, c.CustomerTier, c.IsActive, CAST(c.CreatedAt AS DATE), @BatchID
        FROM Crm.Customers c
        LEFT JOIN Crm.Addresses a ON c.AddressID = a.AddressID;

        PRINT N'[OK] Stg_Customers loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_Customer: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_Product
-- [FA] انتقال محصولات از Catalog.Products به Stg.Stg_Products
-- [EN] Transfer products from Catalog.Products to Stg.Stg_Products
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_Product
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_Products
        (
            ProductID, ProductName, CategoryID, CategoryName, Brand, CompanyName,
            SKU, Barcode, Price, CostPrice, MinStockLevel, QuantityOnHand, Weight, IsActive, ETL_BatchID
        )
        SELECT
            p.ProductID, p.ProductName, p.CategoryID, cat.CategoryName, p.Brand, sup.CompanyName,
            p.SKU, p.Barcode, p.Price, p.CostPrice, p.MinStockLevel,
            ISNULL(inv.TotalQty, 0)        AS QuantityOnHand,
            p.Weight, p.IsActive, @BatchID
        FROM Catalog.Products p
        LEFT JOIN Catalog.Categories cat ON p.CategoryID = cat.CategoryID
        LEFT JOIN Catalog.Suppliers  sup ON p.SupplierID = sup.SupplierID
        LEFT JOIN (
            SELECT ProductID, SUM(QuantityOnHand) AS TotalQty
            FROM Inventory.Inventory
            GROUP BY ProductID
        ) inv ON p.ProductID = inv.ProductID;

        PRINT N'[OK] Stg_Products loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_Product: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_Branch
-- [FA] انتقال شعب از Admin.Branches به Stg.Stg_Branches (جدید)
-- [EN] Transfer branches from Admin.Branches to Stg.Stg_Branches (new)
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_Branch
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_Branches (BranchID, BranchName, City, Country, ETL_BatchID)
        SELECT
            b.BranchID, b.BranchName, a.City, N'Iran', @BatchID
        FROM Admin.Branches b
        LEFT JOIN Crm.Addresses a ON b.AddressID = a.AddressID;

        PRINT N'[OK] Stg_Branches loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_Branch: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_Order
-- [FA] انتقال هدر سفارش از Sales.Orders به Stg.Stg_Orders
--      اصلاح‌شده: حالا تمام ستون‌های مالی منتقل می‌شوند
-- [EN] Transfer order headers from Sales.Orders to Stg.Stg_Orders
--      Fixed: all financial columns are now carried over
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_Order
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_Orders
        (
            OrderID, CustomerID, FirstName, EmployeeID,
            BranchID, BranchName, OrderDate, OrderStatus, OrderSource,
            SubTotalAmount, DiscountAmount, TaxAmount, ShippingCost, FinalAmount,
            ETL_BatchID
        )
        SELECT
            o.OrderID, o.CustomerID, c.FirstName, o.EmployeeID,
            o.BranchID, br.BranchName, o.OrderDate, o.OrderStatus, o.OrderSource,
            o.SubTotalAmount, o.DiscountAmount, o.TaxAmount, o.ShippingCost, o.FinalAmount,
            @BatchID
        FROM Sales.Orders o
        LEFT JOIN Crm.Customers c  ON o.CustomerID = c.CustomerID
        LEFT JOIN Admin.Branches br ON o.BranchID  = br.BranchID;

        PRINT N'[OK] Stg_Orders loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_Order: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_OrderItems
-- [FA] انتقال آیتم‌های سفارش از Sales.OrderItems به Stg.Stg_OrderItems
-- [EN] Transfer order line items from Sales.OrderItems to Stg.Stg_OrderItems
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_OrderItems
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_OrderItems
        (
            OrderItemID, OrderID, ProductID, ProductName, CategoryName,
            Qty, UnitPrice, CostPrice, Discount, CreatedAt, ETL_BatchID
        )
        SELECT
            oi.OrderItemID, oi.OrderID, oi.ProductID, p.ProductName, cat.CategoryName,
            oi.Qty, oi.UnitPrice, p.CostPrice, ISNULL(oi.Discount, 0),
            CAST(o.OrderDate AS DATE), @BatchID
        FROM Sales.OrderItems oi
        INNER JOIN Sales.Orders   o   ON oi.OrderID   = o.OrderID
        LEFT JOIN  Catalog.Products p  ON oi.ProductID = p.ProductID
        LEFT JOIN  Catalog.Categories cat ON p.CategoryID = cat.CategoryID;

        PRINT N'[OK] Stg_OrderItems loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_OrderItems: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadStg_FactSales
-- [FA] ساخت رکورد denormalized فروش با JOIN زدن Orders + OrderItems
--      مستقیماً از OLTP، و نوشتن در Stg.Stg_FactSales.
--      اصلاح‌شده کامل: نسخه قبلی در دیتابیس اشتباه (ShopDW) تعریف شده
--      بود و به یک جدول ساختگی ارجاع می‌داد.
-- [EN] Builds the denormalized sales record by joining Orders + OrderItems
--      directly from OLTP, writing into Stg.Stg_FactSales.
--      Fully fixed: the previous version was defined in the wrong
--      database (ShopDW) and referenced a fictitious table.
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadStg_FactSales
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY


        INSERT INTO Stg.Stg_FactSales
        (
            CustomerID, ProductID, BranchID, OrderID, OrderItemID,
            OrderDate, Qty, UnitPrice, CostPrice, DiscountAmount,
            SalesAmount, TaxAmount, ShippingCost, FinalAmount, ETL_BatchID
        )
        SELECT
            o.CustomerID,
            oi.ProductID,
            o.BranchID,
            o.OrderID,
            oi.OrderItemID,

            o.OrderDate,
            oi.Qty,
            oi.UnitPrice,
            p.CostPrice,
            ISNULL(oi.Discount, 0)                AS DiscountAmount,
            oi.Qty * oi.UnitPrice                       AS SalesAmount,

            -- [FA] تقسیم نسبی مالیات سفارش بین آیتم‌ها بر اساس سهم هر آیتم
            -- [EN] Proportionally allocate order-level tax across line items
            CASE
                WHEN o.SubTotalAmount > 0
                THEN ROUND(o.TaxAmount * (oi.Qty * oi.UnitPrice) / o.SubTotalAmount, 2)
                ELSE 0
            END                                          AS TaxAmount,

            o.ShippingCost,
            o.FinalAmount,
            @BatchID

        FROM Sales.Orders     o
        INNER JOIN Sales.OrderItems oi ON o.OrderID = oi.OrderID
        LEFT JOIN  Catalog.Products p  ON oi.ProductID = p.ProductID;

        PRINT N'[OK] Stg_FactSales loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadStg_FactSales: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Stg.usp_LoadAllStaging
-- [FA] اجرای ترتیبی همه بارگذاری‌های OLTP -> Staging با یک BatchID مشترک
-- [EN] Sequential execution of all OLTP -> Staging loads sharing one BatchID
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_LoadAllStaging
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BatchID INT = CAST(FORMAT(GETDATE(), 'yyyyMMddHHmmss') AS BIGINT) % 2147483647;

    PRINT N'[START] Loading OLTP -> Staging. BatchID = ' + CAST(@BatchID AS VARCHAR);

    EXEC Stg.usp_LoadStg_Customer   @BatchID;
    EXEC Stg.usp_LoadStg_Product    @BatchID;
    EXEC Stg.usp_LoadStg_Branch     @BatchID;
    EXEC Stg.usp_LoadStg_Order      @BatchID;
    EXEC Stg.usp_LoadStg_OrderItems @BatchID;

    PRINT N'[DONE] OLTP -> Staging load complete.';
END;
GO




-------------------

CREATE OR ALTER PROCEDURE Stg.usp_Fact_LoadAllStaging
AS
BEGIN
    SET NOCOUNT ON;

    DECLARE @BatchID INT = CAST(FORMAT(GETDATE(), 'yyyyMMddHHmmss') AS BIGINT) % 2147483647;

    PRINT N'[START] Loading OLTP -> Staging. BatchID = ' + CAST(@BatchID AS VARCHAR);

    EXEC Stg.usp_LoadStg_FactSales  @BatchID;

    PRINT N'[DONE] OLTP -> Staging load complete.';
END;
GO



PRINT N'[SUCCESS] ShopDB v5.0 - OLTP to Staging procedures ready (all bugs fixed).';
GO



-- ============================================================
-- STEP 1: OLTP -> Staging (inside ShopDB)
-- ============================================================
PRINT N'[STEP 1] OLTP -> Staging';
EXEC Stg.usp_LoadAllStaging;
GO

EXEC Stg.usp_Fact_LoadAllStaging;
GO









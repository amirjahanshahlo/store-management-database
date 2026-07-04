/*
================================================================================
  ShopDB/ShopDW | ETL Procedures | SQL Server 2019+
  File    : 03_Load_Stg_to_Dwh_Facts.sql
  Layer   : 2-ETL / 2-Procedures
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] بارگذاری Dwh.FactSales و Dwh.FactReturns از لایه Staging.

       اصلاحات بحرانی نسبت به نسخه قبلی پروژه:
         1. DateKey دیگر Comment نشده — قبلاً به‌صورت "--DateKey" غیرفعال
            شده بود و FactSales بدون کلید تاریخ بارگذاری می‌شد.
         2. باگ بحرانی BranchKey در FactReturns رفع شد: نسخه قبلی
            "db.BranchID = dp.ProductID" را JOIN می‌زد (شعبه را با
            شناسه محصول مقایسه می‌کرد!) که باعث می‌شد BranchKey برای
            هر مرجوعی کاملاً تصادفی/غلط محاسبه شود. اکنون BranchKey
            از طریق Sales.Orders.BranchID (شعبه‌ی سفارش اصلی) گرفته می‌شود.
         3. تمام ارجاعات بدون Schema (DimProduct, DimDate) به Dwh.
            اصلاح شدند.
         4. ستون‌های Reason و Qty که در نسخه قبلی اصلاً INSERT
            نمی‌شدند، اکنون به‌درستی منتقل می‌شوند.
  [EN] Loads Dwh.FactSales and Dwh.FactReturns from the Staging layer.

       Critical fixes vs the previous project version:
         1. DateKey is no longer commented out - it was previously
            disabled as "--DateKey", causing FactSales to load without
            a date key.
         2. Fixed a critical BranchKey bug in FactReturns: the previous
            version joined "db.BranchID = dp.ProductID" (comparing a
            branch ID to a product ID!), making BranchKey essentially
            random/wrong for every return. BranchKey is now correctly
            sourced from Sales.Orders.BranchID (the original order's branch).
         3. All un-prefixed references (DimProduct, DimDate) fixed to Dwh.
         4. The Reason and Qty columns, which were never inserted in the
            previous version, are now correctly carried over.
--------------------------------------------------------------------------------
  [FA] پیش‌نیاز: Dimension ها باید قبل از این فایل بارگذاری شده باشند
       (02_Load_Stg_to_Dwh_Dimensions.sql)
  [EN] Prerequisite: Dimensions must be loaded before this file
       (02_Load_Stg_to_Dwh_Dimensions.sql)
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadFactSales
-- [FA] بارگذاری جدول فروش از Stg.Stg_FactSales (denormalized)
-- [EN] Load the sales fact table from Stg.Stg_FactSales (denormalized)
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadFactSales
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        INSERT INTO Dwh.FactSales
        (
            CustomerKey, ProductKey, BranchKey, DateKey,
            OrderID, OrderItemID,
            Qty, UnitPrice, CostPrice, DiscountAmount,
            SalesAmount, TaxAmount, ShippingCost, FinalAmount
        )
        SELECT
            dc.CustomerKey,
            dp.ProductKey,
            db.BranchKey,
            dd.DateKey,

            s.OrderID,
            s.OrderItemID,

            s.Qty,
            s.UnitPrice,
            s.CostPrice,
            ISNULL(s.DiscountAmount, 0),
            s.SalesAmount,
            s.TaxAmount,
            s.ShippingCost,
            s.FinalAmount

        FROM ShopDB.Stg.Stg_FactSales s
        INNER JOIN Dwh.DimCustomer dc ON s.CustomerID = dc.CustomerID AND dc.IsCurrent = 1
        INNER JOIN Dwh.DimProduct  dp ON s.ProductID  = dp.ProductID  AND dp.IsCurrent = 1
        INNER JOIN Dwh.DimBranch   db ON s.BranchID   = db.BranchID   AND db.IsCurrent = 1
        INNER JOIN Dwh.DimDate     dd ON CAST(s.OrderDate AS DATE) = dd.FullDate

        -- [FA] جلوگیری از درج تکراری همان آیتم سفارش
        -- [EN] Prevent duplicate inserts of the same order item
        WHERE NOT EXISTS (
            SELECT 1 FROM Dwh.FactSales f
            WHERE f.OrderID = s.OrderID
              AND f.OrderItemID = s.OrderItemID
        );

        PRINT N'[OK] FactSales loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows inserted.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadFactSales: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadFactReturns
-- [FA] بارگذاری جدول مرجوعی از Returns.Returns + Returns.ReturnItems (OLTP)
--      نکته بحرانی: BranchKey از Sales.Orders.BranchID گرفته می‌شود
--      (شعبه‌ی سفارش اصلی)، نه از محصول. این رفع باگ اصلی نسخه قبلی است.
-- [EN] Load the returns fact table from Returns.Returns + Returns.ReturnItems (OLTP)
--      Critical note: BranchKey is sourced from Sales.Orders.BranchID
--      (the original order's branch), not from the product. This is
--      the fix for the previous version's core bug.
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadFactReturns
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        INSERT INTO Dwh.FactReturns
        (
            CustomerKey, ProductKey, BranchKey, DateKey,
            ReturnID, OrderID,
            Qty, RefundAmount, Reason
        )
        SELECT
            dc.CustomerKey,
            dp.ProductKey,
            db.BranchKey,
            dd.DateKey,

            r.ReturnID,
            r.OrderID,

            --ri.Qty,
            --ri.RefundAmount,
            --r.Reason

            SUM(ri.Qty) AS Qty,
            SUM(ri.RefundAmount) AS RefundAmount,
            MAX(r.Reason) AS Reason

        FROM ShopDB.Returns.Returns       r
        INNER JOIN ShopDB.Returns.ReturnItems ri ON r.ReturnID  = ri.ReturnID
        INNER JOIN Dwh.DimCustomer  dc ON r.CustomerID = dc.CustomerID AND dc.IsCurrent = 1
        INNER JOIN Dwh.DimProduct   dp ON ri.ProductID = dp.ProductID  AND dp.IsCurrent = 1
        -- [FA] FIX: شعبه مستقیماً از Returns.Returns.BranchID گرفته می‌شود
        --      (که خودش از شعبه سفارش اصلی پر شده) - نه از محصول
        -- [EN] FIX: branch comes directly from Returns.Returns.BranchID
        --      (itself backfilled from the original order's branch) - not from the product
        INNER JOIN Dwh.DimBranch    db ON r.BranchID   = db.BranchID   AND db.IsCurrent = 1
        INNER JOIN Dwh.DimDate      dd ON CAST(r.ReturnDate AS DATE) = dd.FullDate

        WHERE NOT EXISTS (
            SELECT 1 FROM Dwh.FactReturns f
            WHERE f.ReturnID = r.ReturnID
            AND f.ProductKey = dp.ProductKey
        )

        GROUP BY
        dc.CustomerKey,
        dp.ProductKey,
        db.BranchKey,
        dd.DateKey,
        r.ReturnID,
        r.OrderID

        PRINT N'[OK] FactReturns loaded. ' + CAST(@@ROWCOUNT AS VARCHAR) + N' rows inserted.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadFactReturns: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadAllFacts
-- [FA] اجرای ترتیبی همه Fact ها
-- [EN] Sequential execution of all facts
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadAllFacts
AS
BEGIN
    SET NOCOUNT ON;
    PRINT N'[START] Loading all facts...';
    EXEC Dwh.usp_LoadFactSales;
    EXEC Dwh.usp_LoadFactReturns;
    PRINT N'[DONE] All facts loaded.';
END;
GO

PRINT N'[SUCCESS] ShopDW v5.0 - Fact load procedures ready (BranchKey bug fixed).';
GO

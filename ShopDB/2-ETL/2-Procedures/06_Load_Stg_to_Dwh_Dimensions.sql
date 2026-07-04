/*
================================================================================
  ShopDB/ShopDW | ETL Procedures | SQL Server 2019+
  File    : 02_Load_Stg_to_Dwh_Dimensions.sql
  Layer   : 2-ETL / 2-Procedures
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] بارگذاری جداول Dimension از ShopDB.Stg.* به ShopDW.Dwh.* با MERGE
       (پیاده‌سازی SCD Type 2 صحیح: رکورد قبلی بسته می‌شود و یک رکورد
       جدید با IsCurrent=1 درج می‌شود وقتی مقادیر تغییر کرده باشند).

       اصلاحات بحرانی نسبت به نسخه قبلی پروژه:
         1. نام Procedure ها به usp_ یکدست شد (نسخه قبلی هم Load_DimX
            هم LoadDimX داشت که باعث Procedure Not Found در Orchestration می‌شد)
         2. پیشوند Schema Dwh. به تمام ارجاعات جداول DimCustomer/DimProduct/
            DimDate اضافه شد (نسخه قبلی بدون Schema بود و به dbo اشاره می‌کرد)
         3. منطق SCD Type 2 کامل شد: WHEN MATCHED AND تغییر داده
            رکورد فعلی را می‌بندد، و یک INSERT جدا رکورد جدید را اضافه می‌کند
            (نسخه قبلی فقط رکورد قدیمی را می‌بست و رکورد جدید هرگز اضافه نمی‌شد)
  [EN] Loads Dimension tables from ShopDB.Stg.* into ShopDW.Dwh.* using
       MERGE (correct SCD Type 2: the old record is closed and a new
       record with IsCurrent=1 is inserted when values changed).

       Critical fixes vs the previous project version:
         1. Procedure names standardized to usp_ (previous version had
            both Load_DimX and LoadDimX, causing "Procedure Not Found"
            errors in Orchestration)
         2. Dwh. schema prefix added to all DimCustomer/DimProduct/DimDate
            references (previous version had no prefix and pointed to dbo)
         3. SCD Type 2 logic completed: WHEN MATCHED AND changed closes
            the current record, and a separate INSERT adds the new one
            (previous version only closed the old record; the new one
            was never added)
--------------------------------------------------------------------------------
  [FA] پیش‌نیاز: ShopDB.Stg.* باید از قبل پر شده باشد (01_Load_Oltp_to_Stg.sql)
  [EN] Prerequisite: ShopDB.Stg.* must already be populated (01_Load_Oltp_to_Stg.sql)
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadDimCustomer
-- [FA] بارگذاری Dimension مشتری با SCD Type 2 کامل
-- [EN] Load Customer Dimension with full SCD Type 2
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadDimCustomer
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        -- [FA] مرحله ۱: بستن رکوردهای فعلی که مقادیرشان تغییر کرده است
        -- [EN] STEP 1: close current records whose values have changed
        UPDATE tgt
        SET tgt.EndDate   = SYSDATETIME(),
            tgt.IsCurrent = 0
        FROM Dwh.DimCustomer tgt
        INNER JOIN ShopDB.Stg.Stg_Customers src
            ON tgt.CustomerID = src.CustomerID
        WHERE tgt.IsCurrent = 1
          AND (
                ISNULL(tgt.City, '')          <> ISNULL(src.City, '')
             OR ISNULL(tgt.CustomerTier, '')   <> ISNULL(src.CustomerTier, '')
             OR ISNULL(tgt.PhoneNumber, '')    <> ISNULL(src.PhoneNumber, '')
             OR ISNULL(tgt.Email, '')          <> ISNULL(src.Email, '')
          );

        -- [FA] مرحله ۲: درج رکورد جدید برای مشتریانی که یا تازه هستند
        --      یا رکورد قبلی‌شان همین الان بسته شد
        -- [EN] STEP 2: insert a new record for customers that are
        --      either brand new, or whose old record was just closed
        INSERT INTO Dwh.DimCustomer
        (
            CustomerID, FirstName, LastName, FullName, NationalCode, CustomerType,
            City, AddressLine1, BirthDate, Email, PhoneNumber,
            LoyaltyPoints, CustomerTier, IsActive
        )
        SELECT
            src.CustomerID, src.FirstName, src.LastName,
            src.FirstName + N' ' + src.LastName AS FullName,
            src.NationalCode, src.CustomerType,
            src.City, src.AddressLine1, src.BirthDate, src.Email, src.PhoneNumber,
            src.LoyaltyPoints, src.CustomerTier, src.IsActive
        FROM ShopDB.Stg.Stg_Customers src
        WHERE NOT EXISTS (
            SELECT 1 FROM Dwh.DimCustomer tgt
            WHERE tgt.CustomerID = src.CustomerID
              AND tgt.IsCurrent = 1
        );

        PRINT N'[OK] DimCustomer loaded (SCD Type 2). / DimCustomer بارگذاری شد.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadDimCustomer: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadDimProduct
-- [FA] بارگذاری Dimension محصول با SCD Type 2 کامل
-- [EN] Load Product Dimension with full SCD Type 2
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadDimProduct
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        UPDATE tgt
        SET tgt.EndDate   = SYSDATETIME(),
            tgt.IsCurrent = 0
        FROM Dwh.DimProduct tgt
        INNER JOIN ShopDB.Stg.Stg_Products src
            ON tgt.ProductID = src.ProductID
        WHERE tgt.IsCurrent = 1
          AND (
                ISNULL(tgt.Price, 0)           <> ISNULL(src.Price, 0)
             OR ISNULL(tgt.QuantityOnHand, 0)  <> ISNULL(src.QuantityOnHand, 0)
             OR ISNULL(tgt.IsActive, 0)        <> ISNULL(src.IsActive, 0)
          );

        INSERT INTO Dwh.DimProduct
        (
            ProductID, ProductName, CategoryID, CategoryName, Brand, CompanyName,
            SKU, Barcode, Price, CostPrice, QuantityOnHand, Weight, IsActive
        )
        SELECT
            src.ProductID, src.ProductName, src.CategoryID, src.CategoryName, src.Brand, src.CompanyName,
            src.SKU, src.Barcode, src.Price, src.CostPrice, src.QuantityOnHand, src.Weight, src.IsActive
        FROM ShopDB.Stg.Stg_Products src
        WHERE NOT EXISTS (
            SELECT 1 FROM Dwh.DimProduct tgt
            WHERE tgt.ProductID = src.ProductID
              AND tgt.IsCurrent = 1
        );

        PRINT N'[OK] DimProduct loaded (SCD Type 2). / DimProduct بارگذاری شد.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadDimProduct: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadDimBranch
-- [FA] بارگذاری Dimension شعبه از Stg_Branches
--      نکته: این Procedure از منبع Stg.Stg_Branches استفاده می‌کند
--      که در نسخه قبلی پروژه هرگز ساخته نشده بود (اکنون رفع شده).
-- [EN] Load Branch Dimension from Stg_Branches
--      Note: this procedure uses Stg.Stg_Branches as its source,
--      which was never created in the previous project version
--      (now fixed).
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadDimBranch
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        UPDATE tgt
        SET tgt.EndDate   = SYSDATETIME(),
            tgt.IsCurrent = 0
        FROM Dwh.DimBranch tgt
        INNER JOIN ShopDB.Stg.Stg_Branches src
            ON tgt.BranchID = src.BranchID
        WHERE tgt.IsCurrent = 1
          AND ISNULL(tgt.BranchName, '') <> ISNULL(src.BranchName, '');

        INSERT INTO Dwh.DimBranch (BranchID, BranchName, City, Country)
        SELECT src.BranchID, src.BranchName, src.City, src.Country
        FROM ShopDB.Stg.Stg_Branches src
        WHERE NOT EXISTS (
            SELECT 1 FROM Dwh.DimBranch tgt
            WHERE tgt.BranchID = src.BranchID
              AND tgt.IsCurrent = 1
        );

        PRINT N'[OK] DimBranch loaded (SCD Type 2). / DimBranch بارگذاری شد.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_LoadDimBranch: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC: Dwh.usp_LoadAllDimensions
-- [FA] اجرای ترتیبی همه Dimension ها — فراخوانی‌شده از Orchestration
-- [EN] Sequential execution of all dimensions — called from Orchestration
-- ============================================================
CREATE OR ALTER PROCEDURE Dwh.usp_LoadAllDimensions
AS
BEGIN
    SET NOCOUNT ON;
    PRINT N'[START] Loading all dimensions...';
    EXEC Dwh.usp_LoadDimCustomer;
    EXEC Dwh.usp_LoadDimProduct;
    EXEC Dwh.usp_LoadDimBranch;
    PRINT N'[DONE] All dimensions loaded.';
END;
GO

PRINT N'[SUCCESS] ShopDW v5.0 - Dimension load procedures ready (fixed SCD2 + naming).';
GO

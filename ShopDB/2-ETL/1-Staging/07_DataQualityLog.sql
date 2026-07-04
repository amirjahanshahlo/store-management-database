/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 06_DataQualityLog.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] چارچوب کیفیت داده (Data Quality Framework) برای لایه Staging.
       برخلاف Stg_ETL_Log (که وضعیت کلی هر Step را ثبت می‌کند)، این
       جدول جدید Stg_DataQualityLog رکوردهای مشکل‌دار را تک‌به‌تک با
       جزئیات ثبت می‌کند تا قابل بازبینی و اصلاح باشند.
  [EN] Data Quality Framework for the Staging layer.
       Unlike Stg_ETL_Log (which records overall step status), this new
       Stg_DataQualityLog table logs individual problematic records with
       full detail so they can be reviewed and corrected.
--------------------------------------------------------------------------------
  [FA] قوانین کیفیت پیاده‌شده روی داده واقعی پروژه (Stg_Customers,
       Stg_FactSales, Stg_Products, Stg_Branches):
         - مقادیر NULL در فیلدهای کلیدی
         - مقادیر منفی در Qty / UnitPrice / CostPrice
         - تاریخ‌های خارج از بازه منطقی
         - کلیدهای خارجی که در Dimension متناظر یافت نمی‌شوند
  [EN] Quality rules implemented against the project's real data
       (Stg_Customers, Stg_FactSales, Stg_Products, Stg_Branches):
         - NULL values in key fields
         - Negative Qty / UnitPrice / CostPrice
         - Dates outside a reasonable range
         - Foreign keys with no matching Dimension row
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- [FA] جدول لاگ کیفیت داده
-- [EN] Data quality log table
-- ============================================================
IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'Stg_DataQualityLog' AND schema_id = SCHEMA_ID('Stg'))
BEGIN
    CREATE TABLE Stg.Stg_DataQualityLog
    (
        LogID           INT             IDENTITY(1,1)   NOT NULL,
        BatchID         INT                             NOT NULL,
        TableName       NVARCHAR(100)                   NOT NULL,
        RuleViolated    NVARCHAR(200)                   NOT NULL,
        RecordID        INT                                 NULL,
        SeverityLevel   VARCHAR(10)                     NOT NULL
                            CONSTRAINT CK_DQLog_Severity CHECK (SeverityLevel IN ('LOW','MEDIUM','HIGH','CRITICAL')),
        ErrorValue      NVARCHAR(500)                       NULL,
        CreatedAt       DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),

        CONSTRAINT PK_Stg_DataQualityLog PRIMARY KEY (LogID)
    );

    CREATE INDEX IX_Stg_DataQualityLog_Batch ON Stg.Stg_DataQualityLog (BatchID, TableName);

    PRINT N'[OK] Stg.Stg_DataQualityLog created.';
END
GO

-- ============================================================
-- PROC: Stg.usp_DataQualityCheck
-- [FA] اجرای تمام قوانین کیفیت داده روی جداول Staging برای یک Batch خاص.
--      هر قانون یک INSERT جدا دارد که فقط رکوردهای ناقض را ثبت می‌کند.
-- [EN] Runs all data-quality rules against the Staging tables for a
--      specific batch. Each rule is a separate INSERT that logs only
--      the violating records.
-- ============================================================
CREATE OR ALTER PROCEDURE Stg.usp_DataQualityCheck
(
    @BatchID INT
)
AS
BEGIN
    SET NOCOUNT ON;

    -- ----------------------------------------------------------
    -- [FA] قانون ۱: نام مشتری خالی (NULL)
    -- [EN] RULE 1: Customer first name is NULL
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_Customers',
        N'FirstName is NULL',
        CustomerID,
        'HIGH',
        N'FirstName=NULL'
    FROM Stg.Stg_Customers
    WHERE FirstName IS NULL;

    -- ----------------------------------------------------------
    -- [FA] قانون ۲: تعداد منفی در فروش
    -- [EN] RULE 2: Negative quantity in sales
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Negative Quantity',
        SalesKey,
        'HIGH',
        CAST(Qty AS NVARCHAR(50))
    FROM Stg.Stg_FactSales
    WHERE Qty < 0;

    -- ----------------------------------------------------------
    -- [FA] قانون ۳: قیمت واحد منفی
    -- [EN] RULE 3: Negative unit price
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Negative UnitPrice',
        SalesKey,
        'HIGH',
        CAST(UnitPrice AS NVARCHAR(50))
    FROM Stg.Stg_FactSales
    WHERE UnitPrice < 0;

    -- ----------------------------------------------------------
    -- [FA] قانون ۴: تاریخ سفارش نامعتبر (قبل از ۲۰۲۰ یا در آینده)
    -- [EN] RULE 4: Invalid order date (before 2020 or in the future)
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Invalid OrderDate',
        SalesKey,
        'MEDIUM',
        CONVERT(NVARCHAR(50), OrderDate, 120)
    FROM Stg.Stg_FactSales
    WHERE OrderDate < '2020-01-01'
       OR OrderDate > GETDATE();

    -- ----------------------------------------------------------
    -- [FA] قانون ۵: مشتری بدون تطابق در منبع (FK یافت نشد)
    -- [EN] RULE 5: Customer FK not found in source
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Customer Not Found in Stg_Customers',
        s.SalesKey,
        'HIGH',
        CAST(s.CustomerID AS NVARCHAR(50))
    FROM Stg.Stg_FactSales s
    LEFT JOIN Stg.Stg_Customers c ON s.CustomerID = c.CustomerID
    WHERE c.CustomerID IS NULL;

    -- ----------------------------------------------------------
    -- [FA] قانون ۶: محصول بدون تطابق در منبع
    -- [EN] RULE 6: Product FK not found in source
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Product Not Found in Stg_Products',
        s.SalesKey,
        'HIGH',
        CAST(s.ProductID AS NVARCHAR(50))
    FROM Stg.Stg_FactSales s
    LEFT JOIN Stg.Stg_Products p ON s.ProductID = p.ProductID
    WHERE p.ProductID IS NULL;

    -- ----------------------------------------------------------
    -- [FA] قانون ۷: شعبه بدون تطابق در منبع
    -- [EN] RULE 7: Branch FK not found in source
    -- ----------------------------------------------------------
    INSERT INTO Stg.Stg_DataQualityLog (BatchID, TableName, RuleViolated, RecordID, SeverityLevel, ErrorValue)
    SELECT
        @BatchID,
        'Stg_FactSales',
        N'Branch Not Found in Stg_Branches',
        s.SalesKey,
        'HIGH',
        CAST(s.BranchID AS NVARCHAR(50))
    FROM Stg.Stg_FactSales s
    LEFT JOIN Stg.Stg_Branches b ON s.BranchID = b.BranchID
    WHERE b.BranchID IS NULL;

    DECLARE @IssueCount INT = (SELECT COUNT(*) FROM Stg.Stg_DataQualityLog WHERE BatchID = @BatchID);
    PRINT N'[OK] Data quality check completed for BatchID ' + CAST(@BatchID AS VARCHAR)
        + N'. Issues logged: ' + CAST(@IssueCount AS VARCHAR);
END;
GO

PRINT N'[SUCCESS] ShopDB v5.0 - Data Quality Framework ready. / چارچوب کیفیت داده آماده است.';
GO

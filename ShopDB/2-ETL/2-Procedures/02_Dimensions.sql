/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 02_Dimensions.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد جداول Dimension در Schema Dwh با پشتیبانی SCD Type 2.
       هر Dimension شامل StartDate / EndDate / IsCurrent است که امکان
       ردیابی تغییرات تاریخی (مثلاً تغییر شهر مشتری) را فراهم می‌کند.
  [EN] Creates Dimension tables in the Dwh schema with SCD Type 2 support.
       Each dimension includes StartDate / EndDate / IsCurrent to enable
       historical change tracking (e.g. a customer's city changing).
--------------------------------------------------------------------------------
  [FA] جداول:
  [EN] Tables:
    Dwh.DimCustomer  - [FA] ابعاد مشتری         [EN] Customer dimension
    Dwh.DimProduct   - [FA] ابعاد محصول         [EN] Product dimension
    Dwh.DimBranch    - [FA] ابعاد شعبه          [EN] Branch dimension
    Dwh.DimDate      - [FA] ابعاد تاریخ         [EN] Date dimension
================================================================================
*/

USE ShopDW;
GO

BEGIN TRANSACTION T_Dim_Create;
BEGIN TRY

-- ============================================================
-- TABLE: Dwh.DimCustomer
-- [FA] ابعاد مشتری با SCD Type 2
-- [EN] Customer dimension with SCD Type 2
-- ============================================================
CREATE TABLE Dwh.DimCustomer
(
    CustomerKey     INT             IDENTITY(1,1)   NOT NULL,   -- [FA] کلید مصنوعی | [EN] Surrogate key
    CustomerID      INT                             NOT NULL,   -- [FA] کلید طبیعی از ShopDB | [EN] Natural key from ShopDB

    FirstName       NVARCHAR(100)                       NULL,
    LastName        NVARCHAR(100)                       NULL,
    FullName        NVARCHAR(200)                       NULL,
    NationalCode    VARCHAR(20)                         NULL,
    CustomerType    VARCHAR(20)                         NULL,

    City            NVARCHAR(100)                       NULL,
    AddressLine1    NVARCHAR(200)                       NULL,

    BirthDate       DATE                                NULL,
    Email           VARCHAR(255)                        NULL,
    PhoneNumber     VARCHAR(20)                         NULL,

    LoyaltyPoints   INT                                 NULL,
    CustomerTier    VARCHAR(20)                         NULL,
    IsActive        BIT                                 NULL,

    -- [FA] فیلدهای SCD Type 2
    -- [EN] SCD Type 2 fields
    StartDate       DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimCustomer_Start DEFAULT SYSDATETIME(),
    EndDate         DATETIME2(0)                        NULL,
    IsCurrent       BIT             NOT NULL    CONSTRAINT DF_DimCustomer_Current DEFAULT 1,

    DW_LoadDate     DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimCustomer_Load DEFAULT SYSDATETIME(),

    CONSTRAINT PK_DimCustomer PRIMARY KEY (CustomerKey)
);

-- ============================================================
-- TABLE: Dwh.DimProduct
-- [FA] ابعاد محصول با SCD Type 2
-- [EN] Product dimension with SCD Type 2
-- ============================================================
CREATE TABLE Dwh.DimProduct
(
    ProductKey      INT             IDENTITY(1,1)   NOT NULL,
    ProductID       INT                             NOT NULL,

    ProductName     NVARCHAR(200)                       NULL,
    CategoryID      INT                                 NULL,
    CategoryName    NVARCHAR(100)                       NULL,
    Brand           NVARCHAR(100)                       NULL,
    CompanyName     NVARCHAR(200)                       NULL,   -- [FA] نام تامین‌کننده | [EN] Supplier name

    SKU             VARCHAR(50)                         NULL,
    Barcode         VARCHAR(50)                         NULL,
    Price           DECIMAL(18, 2)                      NULL,
    CostPrice       DECIMAL(18, 2)                      NULL,
    QuantityOnHand  INT                                 NULL,
    Weight          DECIMAL(10, 2)                      NULL,
    IsActive        BIT                                 NULL,

    StartDate       DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimProduct_Start DEFAULT SYSDATETIME(),
    EndDate         DATETIME2(0)                        NULL,
    IsCurrent       BIT             NOT NULL    CONSTRAINT DF_DimProduct_Current DEFAULT 1,

    DW_LoadDate     DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimProduct_Load DEFAULT SYSDATETIME(),

    CONSTRAINT PK_DimProduct PRIMARY KEY (ProductKey)
);

-- ============================================================
-- TABLE: Dwh.DimBranch
-- [FA] ابعاد شعبه با SCD Type 2
-- [EN] Branch dimension with SCD Type 2
-- ============================================================
CREATE TABLE Dwh.DimBranch
(
    BranchKey       INT             IDENTITY(1,1)   NOT NULL,
    BranchID        INT                             NOT NULL,

    BranchName      NVARCHAR(150)                       NULL,
    City            NVARCHAR(100)                       NULL,
    Country         NVARCHAR(100)                       NULL,

    StartDate       DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimBranch_Start DEFAULT SYSDATETIME(),
    EndDate         DATETIME2(0)                        NULL,
    IsCurrent       BIT             NOT NULL    CONSTRAINT DF_DimBranch_Current DEFAULT 1,

    DW_LoadDate     DATETIME2(0)    NOT NULL    CONSTRAINT DF_DimBranch_Load DEFAULT SYSDATETIME(),

    CONSTRAINT PK_DimBranch PRIMARY KEY (BranchKey)
);

-- ============================================================
-- TABLE: Dwh.DimDate
-- [FA] ابعاد تاریخ — بدون SCD (تاریخ تغییر نمی‌کند)
--      کلید اصلی به فرمت YYYYMMDD برای JOIN سریع با Fact
-- [EN] Date dimension — no SCD needed (dates don't change)
--      Primary key in YYYYMMDD format for fast Fact joins
-- ============================================================
CREATE TABLE Dwh.DimDate

(

    DateKey                 INT             NOT NULL,
    FullDate                DATE            NOT NULL,

    Year                    SMALLINT        NOT NULL,
    Quarter                 TINYINT         NOT NULL,
    Month                   TINYINT         NOT NULL,
    MonthName               NVARCHAR(20)    NOT NULL,
    Day                     TINYINT         NOT NULL,

    DayOfWeek               TINYINT         NOT NULL,
    DayName                 NVARCHAR(20)    NOT NULL,

    IsWeekend               BIT             NOT NULL,

    DayOfYear               SMALLINT        NOT NULL,
    WeekOfYear              TINYINT         NOT NULL,
    ISOYear                 SMALLINT        NOT NULL,

    PersianDate             CHAR(10)        NOT NULL,
    PersianYear             SMALLINT        NOT NULL,
    PersianMonth            TINYINT         NOT NULL,
    PersianMonthName        NVARCHAR(20)    NOT NULL,
    PersianDay              TINYINT         NOT NULL,
    PersianQuarter          TINYINT         NOT NULL,
    PersianHalfYear         TINYINT         NOT NULL,
    PersianDayOfYear        SMALLINT        NOT NULL,

    FiscalYear              SMALLINT        NOT NULL,
    FiscalQuarter           TINYINT         NOT NULL,
    FiscalHalfYear          TINYINT         NOT NULL,

    IsLeapYearGregorian     BIT             NOT NULL,

    IsMonthStart            BIT             NOT NULL,
    IsMonthEnd              BIT             NOT NULL,
    IsYearStart             BIT             NOT NULL,
    IsYearEnd               BIT             NOT NULL,

    IsHoliday               BIT             NOT NULL,
    IsWorkingDay            BIT             NOT NULL,

    HijriYear               SMALLINT        NULL,
    HijriMonth              TINYINT         NULL,
    HijriDay                TINYINT         NULL,

  


    CONSTRAINT PK_DimDate PRIMARY KEY (DateKey)
);

    COMMIT TRANSACTION T_Dim_Create;
    PRINT N'[OK] All dimension tables created. / تمام جداول Dimension ایجاد شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Dim_Create;
    PRINT N'[ERROR] Dimension creation failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- [FA] Unique Constraint روی کلید طبیعی برای رکوردهای فعلی (IsCurrent=1)
--      با Filtered Index، چون هر مشتری می‌تواند چند رکورد تاریخی
--      (IsCurrent=0) داشته باشد ولی فقط یک رکورد فعلی.
-- [EN] Unique constraint on the natural key for current records
--      (IsCurrent=1), using a filtered index since each customer can
--      have multiple historical rows (IsCurrent=0) but only one current row.
-- ============================================================
CREATE UNIQUE INDEX UX_DimCustomer_CustomerID_Current
    ON Dwh.DimCustomer (CustomerID)
    WHERE IsCurrent = 1;

CREATE UNIQUE INDEX UX_DimProduct_ProductID_Current
    ON Dwh.DimProduct (ProductID)
    WHERE IsCurrent = 1;

CREATE UNIQUE INDEX UX_DimBranch_BranchID_Current
    ON Dwh.DimBranch (BranchID)
    WHERE IsCurrent = 1;
GO

PRINT N'[SUCCESS] ShopDW v5.0 - Dimensions ready: DimCustomer, DimProduct, DimBranch, DimDate.';
GO



/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 01_Create_Staging_Tables.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد جداول Staging (لایه میانی ETL) داخل دیتابیس ShopDB.
       این جداول داده‌های خام را از OLTP دریافت می‌کنند، در 02_Cleaning.sql
       و 03_Duplicate_Handling.sql تمیز می‌شوند، و سپس در فایل‌های
       2-Procedures به Dwh.Dim* /Dwh.Fact* (در ShopDW) منتقل می‌شوند.
  [EN] Creates ETL Staging tables (intermediate layer) inside ShopDB.
       These tables receive raw data from OLTP, get cleaned in
       02_Cleaning.sql and 03_Duplicate_Handling.sql, and are then
       forwarded by the 2-Procedures scripts to Dwh.Dim* /Dwh.Fact*
       (inside ShopDW).
--------------------------------------------------------------------------------
  [FA] مسیر ETL:
  [EN] ETL pipeline:
    ShopDB (OLTP) ──► ShopDB.Stg.* ──► ShopDW.Dwh.Dim* / Dwh.Fact* ──► Power BI

  [FA] جداول:
  [EN] Tables:
    Stg.Stg_Customers   - [FA] داده خام مشتریان           [EN] Raw customer data
    Stg.Stg_Products    - [FA] داده خام محصولات           [EN] Raw product data
    Stg.Stg_Branches    - [FA] داده خام شعب               [EN] Raw branch data
    Stg.Stg_Orders      - [FA] داده خام سفارشات (هدر)     [EN] Raw order header data
    Stg.Stg_OrderItems  - [FA] داده خام آیتم سفارش        [EN] Raw order line items
    Stg.Stg_FactSales    - [FA] فروش denormalized آماده Fact  [EN] Denormalized sales ready for Fact load
    Stg.Stg_ETL_Log     - [FA] لاگ اجرای ETL              [EN] ETL run log
================================================================================

*/

USE ShopDB;
GO

-- ============================================================
-- [FA] ایجاد جداول در یک Transaction واحد
-- [EN] Create all staging tables in a single transaction
-- ============================================================
BEGIN TRANSACTION T_Stg_Create;
BEGIN TRY

-- ============================================================
-- TABLE 1: Stg.Stg_Customers
-- [FA] داده خام مشتریان از CSV یا OLTP
--      مقصد: Dwh.DimCustomer
-- [EN] Raw customer data from CSV or OLTP
--      Destination: Dwh.DimCustomer
-- ============================================================
CREATE TABLE Stg.Stg_Customers
(
    -- [FA] کلید اصلی از سیستم منبع
    -- [EN] Source system primary key
    CustomerID          INT,

    -- [FA] اطلاعات هویتی
    -- [EN] Identity information
    FirstName           NVARCHAR(100),
    LastName            NVARCHAR(100),
    NationalCode        VARCHAR(20),
    CustomerType        VARCHAR(20),

    -- [FA] آدرس (Denormalized برای سادگی ETL)
    -- [EN] Address (denormalized for ETL simplicity)
    City                NVARCHAR(100),
    StateProvince       NVARCHAR(100),
    AddressLine1        NVARCHAR(200),

    -- [FA] اطلاعات تماس
    -- [EN] Contact information
    BirthDate           DATE,
    Email               VARCHAR(255),
    PhoneNumber         VARCHAR(20),

    -- [FA] وضعیت وفاداری
    -- [EN] Loyalty status
    LoyaltyPoints       INT,
    CustomerTier        VARCHAR(20),

    IsActive            BIT,
    CreatedAt           DATE,

    -- [FA] ستون‌های ETL: برای ردیابی و Debug
    -- [EN] ETL columns: for tracking and debugging
    ETL_LoadDate        DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error'))
);

-- ============================================================
-- TABLE 2: Stg.Stg_Products
-- [FA] داده خام محصولات
--      مقصد: Dwh.DimProduct
-- [EN] Raw product data
--      Destination: Dwh.DimProduct
-- ============================================================
CREATE TABLE Stg.Stg_Products
(
    ProductID           INT,
    ProductName         NVARCHAR(200),
    CategoryID          INT,

    -- [FA] Denormalized از جدول Categories
    -- [EN] Denormalized from Categories table
    CategoryName        NVARCHAR(100),
    Brand               NVARCHAR(100),

    -- [FA] نام تامین‌کننده (Denormalized از Suppliers)
    -- [EN] Supplier name (denormalized from Suppliers)
    CompanyName         NVARCHAR(200),

    SKU                 VARCHAR(50),
    Barcode             VARCHAR(50),
    Price               DECIMAL(18, 2),
    CostPrice           DECIMAL(18, 2),
    MinStockLevel       INT,

    -- [FA] جمع موجودی همه شعب از Inventory.Inventory
    -- [EN] Total stock across all branches from Inventory.Inventory
    QuantityOnHand      INT,
    Weight              DECIMAL(10, 2),
    IsActive            BIT,

    ETL_LoadDate        DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error'))
);

-- ============================================================
-- TABLE 3: Stg.Stg_Orders
-- [FA] داده خام سفارشات (هدر سفارش)
--      مقصد: Dwh.FactSales
-- [EN] Raw order data (order header)
--      Destination: Dwh.FactSales
-- ============================================================
CREATE TABLE Stg.Stg_Orders
(
    OrderID             INT,
    CustomerID          INT,

    -- [FA] نام مشتری برای سهولت Debug
    -- [EN] Customer name for debugging convenience
    FirstName           NVARCHAR(100),

    EmployeeID          INT,
    BranchID            INT,
    BranchName          NVARCHAR(100),
    OrderDate           DATETIME,
    OrderStatus         VARCHAR(50),
    OrderSource         VARCHAR(50),

    -- [FA] اطلاعات مالی سفارش
    -- [EN] Order financial details
    SubTotalAmount      DECIMAL(18, 2),
    DiscountAmount      DECIMAL(18, 2),
    TaxAmount           DECIMAL(18, 2),
    ShippingCost        DECIMAL(18, 2),
    FinalAmount         DECIMAL(18, 2),

    ShippingMethod      VARCHAR(50),
    TransactionID       VARCHAR(100),
    City_Send           NVARCHAR(100),

    ETL_LoadDate        DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error'))
);

-- ============================================================
-- TABLE 4: Stg.Stg_OrderItems
-- [FA] داده خام آیتم‌های سفارش (بالاترین حجم داده)
--      مقصد: Dwh.FactSales
--      ستون‌های محاسباتی PERSISTED برای بهبود Performance
-- [EN] Raw order items data (highest volume table)
--      Destination: Dwh.FactSales
--      PERSISTED computed columns for better performance
-- ============================================================
CREATE TABLE Stg.Stg_OrderItems
(
    OrderItemID         INT,
    OrderID             INT,
    ProductID           INT,

    -- [FA] Denormalized برای سرعت بارگذاری Fact
    -- [EN] Denormalized for faster Fact table loading
    ProductName         NVARCHAR(200),
    CategoryName        NVARCHAR(100),

    Qty                 INT,
    UnitPrice           DECIMAL(18, 2),
    CostPrice           DECIMAL(18, 2),
    Discount            DECIMAL(18, 2),

    -- [FA] ستون محاسباتی: مجموع خط سفارش بعد از تخفیف
    -- [EN] Computed: line total after discount
    LineTotal           AS (Qty * UnitPrice - Discount)             PERSISTED,

    -- [FA] ستون محاسباتی: سود ناخالص این آیتم
    -- [EN] Computed: gross profit for this item
    GrossProfit         AS (Qty * (UnitPrice - CostPrice) - Discount) PERSISTED,

    CreatedAt           DATE,

    ETL_LoadDate        DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error'))
);

-- ============================================================
-- TABLE 5: Stg.Stg_ETL_Log
-- [FA] لاگ تفصیلی هر اجرای ETL
--      هر بار اجرا یک BatchID جدید دریافت می‌کند
--      برای نظارت، Debug، و بازیابی در صورت خطا
-- [EN] Detailed log for each ETL run.
--      Each run receives a unique BatchID.
--      Used for monitoring, debugging, and failure recovery.
-- ============================================================
CREATE TABLE Stg.Stg_ETL_Log

(
    LogID               INT             IDENTITY(1,1)   NOT NULL,
    BatchID             INT                             NOT NULL,
    StepName            NVARCHAR(100)                   NOT NULL,
    TableName           NVARCHAR(100)                   NOT NULL,
    RowsExtracted       INT                                 NULL,
    RowsLoaded          INT                                 NULL,
    RowsRejected        INT                                 NULL,
    StartTime           DATETIME2(0)                    NOT NULL,
    EndTime             DATETIME2(0)                        NULL,

    -- [FA] مدت اجرا (ثانیه) — محاسباتی و PERSISTED
    -- [EN] Execution duration (seconds) — computed and persisted
    DurationSeconds     AS DATEDIFF(SECOND, StartTime, EndTime)     PERSISTED,

    -- [FA] وضعیت اجرا
    -- [EN] Execution status
    Status              VARCHAR(20)     NOT NULL    DEFAULT 'Running'
                                        CHECK (Status IN ('Running', 'Success', 'Failed')),
    ErrorMessage        NVARCHAR(MAX)                   NULL,
    CreatedAt           DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),

    CONSTRAINT PK_ETL_Log PRIMARY KEY (LogID)
);

-- ============================================================
-- TABLE 5: Stg.Stg_Branches
-- [FA] داده خام شعب از Admin.Branches - مقصد: Dwh.DimBranch
--      نکته: این جدول در نسخه قبلی استفاده می‌شد ولی هرگز
--      CREATE TABLE نشده بود - باگ بحرانی که در v5.0 رفع شد.
-- [EN] Raw branch data from Admin.Branches - Destination: Dwh.DimBranch
--      Note: referenced by procedures in the previous version but
--      never CREATE-d - a critical bug fixed in v5.0.
-- ============================================================
CREATE TABLE Stg.Stg_Branches
(
    BranchID            INT,
    BranchName          NVARCHAR(150),
    City                NVARCHAR(100),
    Country             NVARCHAR(100),

    ETL_LoadDate        DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error'))
);

-- ============================================================
-- TABLE 6: Stg.Stg_FactSales
-- [FA] فروش denormalized آماده بارگذاری در Dwh.FactSales.
--      حاصل JOIN زدن Stg_Orders و Stg_OrderItems - یک ردیف به ازای
--      هر آیتم سفارش. کلیدها هنوز Natural Key هستند (نه Surrogate)؛
--      تبدیل به Surrogate Key در 02-Procedures انجام می‌شود.
-- [EN] Denormalized sales ready to load into Dwh.FactSales.
--      Produced by joining Stg_Orders and Stg_OrderItems - one row
--      per order line item. Keys are still Natural Keys (not
--      Surrogate); conversion happens in 02-Procedures.
-- ============================================================
CREATE TABLE Stg.Stg_FactSales
(
    SalesKey            INT             IDENTITY(1,1)   NOT NULL,

    CustomerID          INT                             NOT NULL,
    ProductID           INT                             NOT NULL,
    BranchID            INT                             NOT NULL,

    OrderID             INT                             NOT NULL,
    OrderItemID         INT                             NOT NULL,

    OrderDate           DATETIME2(0)                        NULL,

    Qty                 INT                                 NULL,
    UnitPrice           DECIMAL(18, 2)                      NULL,
    CostPrice           DECIMAL(18, 2)                      NULL,
    DiscountAmount      DECIMAL(18, 2)                      NULL,
    SalesAmount         DECIMAL(18, 2)                      NULL,
    TaxAmount           DECIMAL(18, 2)                      NULL,
    ShippingCost        DECIMAL(18, 2)                      NULL,
    FinalAmount         DECIMAL(18, 2)                      NULL,

    DW_LoadDate         DATETIME2(0)    NOT NULL    DEFAULT SYSDATETIME(),
    ETL_BatchID         INT             NOT NULL    DEFAULT 0,
    ETL_Status          VARCHAR(20)     NOT NULL    DEFAULT 'Pending'
                                        CHECK (ETL_Status IN ('Pending', 'Processed', 'Error')),

    CONSTRAINT PK_Stg_FactSales PRIMARY KEY (SalesKey)
);

----------------------------------------------------------------------

    COMMIT TRANSACTION T_Stg_Create;
    PRINT N'[OK] All staging tables created successfully. / تمام جداول Staging ایجاد شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Stg_Create;
    PRINT N'[ERROR] Staging table creation failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO




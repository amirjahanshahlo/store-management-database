/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 03_Facts.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد جداول Fact در Schema Dwh: مرکز Star Schema.
       FactSales بیشترین حجم داده را دارد و معیارهای اصلی کسب‌وکار
       (فروش، سود، تخفیف) را نگه می‌دارد. FactReturns جدول Fact دوم
       برای تحلیل نرخ مرجوعی است.
  [EN] Creates Fact tables in the Dwh schema: the center of the Star Schema.
       FactSales holds the highest data volume and the core business
       measures (sales, profit, discount). FactReturns is a second Fact
       table for return-rate analysis.
--------------------------------------------------------------------------------
  [FA] پیش‌نیاز: 02_Dimensions.sql باید قبل از این فایل اجرا شده باشد.
  [EN] Prerequisite: 02_Dimensions.sql must run before this file.
================================================================================
*/

USE ShopDW;
GO

BEGIN TRANSACTION T_Fact_Create;
BEGIN TRY

-- ============================================================
-- TABLE: Dwh.FactSales
-- [FA] جدول مرکزی Star Schema — یک رکورد به ازای هر آیتم سفارش
-- [EN] Central Star Schema table — one record per order line item
-- ============================================================
CREATE TABLE Dwh.FactSales
(
    SalesKey        BIGINT          IDENTITY(1,1)   NOT NULL,

    -- [FA] کلیدهای خارجی به Dimension ها
    -- [EN] Foreign keys to Dimensions
    CustomerKey     INT                             NOT NULL,
    ProductKey      INT                             NOT NULL,
    BranchKey       INT                             NOT NULL,
    DateKey         INT                             NOT NULL,

    -- [FA] ابعاد منحط (نگه‌داری‌شده در Fact، بدون Dimension جداگانه)
    -- [EN] Degenerate dimensions (kept in Fact, no separate Dimension)
    OrderID         INT                             NOT NULL,
    OrderItemID     INT                             NOT NULL,

    -- [FA] معیارهای قابل تجمیع
    -- [EN] Additive measures
    Qty             INT                             NOT NULL,
    UnitPrice       DECIMAL(18, 2)                  NOT NULL,
    CostPrice       DECIMAL(18, 2)                      NULL,
    DiscountAmount  DECIMAL(18, 2)                  NOT NULL    CONSTRAINT DF_FactSales_Discount DEFAULT 0,
    SalesAmount     DECIMAL(18, 2)                  NOT NULL,   -- [FA] Qty × UnitPrice | [EN] Qty × UnitPrice
    TaxAmount       DECIMAL(18, 2)                      NULL,
    ShippingCost    DECIMAL(18, 2)                      NULL,
    FinalAmount     DECIMAL(18, 2)                      NULL,

    -- [FA] ستون محاسباتی: سود ناخالص این آیتم
    -- [EN] Computed column: gross profit for this item
    ProfitAmount    AS (SalesAmount - (Qty * ISNULL(CostPrice, 0)) - DiscountAmount)   PERSISTED,

    DW_LoadDate     DATETIME2(0)    NOT NULL    CONSTRAINT DF_FactSales_Load DEFAULT SYSDATETIME(),

    CONSTRAINT PK_FactSales PRIMARY KEY (SalesKey),

    CONSTRAINT FK_FactSales_Customer FOREIGN KEY (CustomerKey) REFERENCES Dwh.DimCustomer (CustomerKey),
    CONSTRAINT FK_FactSales_Product  FOREIGN KEY (ProductKey)  REFERENCES Dwh.DimProduct  (ProductKey),
    CONSTRAINT FK_FactSales_Branch   FOREIGN KEY (BranchKey)   REFERENCES Dwh.DimBranch   (BranchKey),
    CONSTRAINT FK_FactSales_Date     FOREIGN KEY (DateKey)     REFERENCES Dwh.DimDate     (DateKey),

    -- [FA] جلوگیری از درج تکراری همان آیتم سفارش
    -- [EN] Prevent duplicate inserts of the same order line item
    CONSTRAINT UQ_FactSales_OrderItem UNIQUE (OrderID, OrderItemID)
);

-- ============================================================
-- TABLE: Dwh.FactReturns
-- [FA] Fact دوم برای تحلیل مرجوعی — یک رکورد به ازای هر مرجوعی
--      نکته مهم: کلید BranchKey از طریق شعبه‌ی همان سفارش اصلی
--      (نه محصول) پر می‌شود — این باگی بود که در نسخه قبلی پروژه
--      اشتباهاً BranchKey را با JOIN روی ProductID محاسبه می‌کرد.
-- [EN] Second Fact table for return analysis — one record per return.
--      Important: BranchKey is populated from the original order's
--      branch (not the product) — this was a bug in the previous
--      project version, which incorrectly computed BranchKey by
--      joining on ProductID.
-- ============================================================
CREATE TABLE Dwh.FactReturns
(
    ReturnFactKey   BIGINT          IDENTITY(1,1)   NOT NULL,

    CustomerKey     INT                             NOT NULL,
    ProductKey      INT                             NOT NULL,
    BranchKey       INT                             NOT NULL,
    DateKey         INT                             NOT NULL,

    ReturnID        INT                             NOT NULL,
    OrderID         INT                             NOT NULL,

    Qty             INT                             NOT NULL    CONSTRAINT DF_FactReturns_Qty DEFAULT 1,
    RefundAmount    DECIMAL(18, 2)                      NULL,
    Reason          NVARCHAR(500)                       NULL,

    DW_LoadDate     DATETIME2(0)    NOT NULL    CONSTRAINT DF_FactReturns_Load DEFAULT SYSDATETIME(),

    CONSTRAINT PK_FactReturns PRIMARY KEY (ReturnFactKey),

    CONSTRAINT FK_FactReturns_Customer FOREIGN KEY (CustomerKey) REFERENCES Dwh.DimCustomer (CustomerKey),
    CONSTRAINT FK_FactReturns_Product  FOREIGN KEY (ProductKey)  REFERENCES Dwh.DimProduct  (ProductKey),
    CONSTRAINT FK_FactReturns_Branch   FOREIGN KEY (BranchKey)   REFERENCES Dwh.DimBranch   (BranchKey),
    CONSTRAINT FK_FactReturns_Date     FOREIGN KEY (DateKey)     REFERENCES Dwh.DimDate     (DateKey),

    CONSTRAINT UQ_FactReturns_ReturnProduct UNIQUE (ReturnID, ProductKey)
);

    COMMIT TRANSACTION T_Fact_Create;
    PRINT N'[OK] Fact tables created. / جداول Fact ایجاد شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Fact_Create;
    PRINT N'[ERROR] Fact table creation failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

PRINT N'[SUCCESS] ShopDW v5.0 - Fact tables ready: FactSales, FactReturns.';
GO

/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 02_Tables.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد تمام ۲۳ جدول OLTP به ترتیب صحیح وابستگی (Foreign Key Order).
       هر گروه در یک Transaction جداگانه با TRY/CATCH اجرا می‌شود تا در
       صورت بروز خطا، فقط همان گروه Rollback شود.
  [EN] Creates all 23 OLTP tables in correct dependency (FK) order.
       Each group runs inside its own TRY/CATCH transaction so a failure
       only rolls back that specific group, not the entire script.
--------------------------------------------------------------------------------
  [FA] ترتیب ایجاد جداول (23 جدول):
  ─────────────────────────────────────────────
  Infrastructure
    01. Crm.Addresses
    02. Admin.Branches
    03. Hr.Departments
    04. Hr.Employees
  Customer & Loyalty
    05. Crm.Customers
    06. Crm.CustomerActivity
  Product Catalogue
    07. Catalog.Categories
    08. Catalog.Suppliers
    09. Catalog.Products
    10. Catalog.ProductPriceHistory
  Inventory Management
    11. Inventory.Inventory
    12. Inventory.InventoryTransactions
  Promotions
    13. Marketing.Coupons
    14. Marketing.CouponUsage
  Order Lifecycle
    15. Sales.Orders
    16. Sales.OrderStatusHistory
    17. Sales.OrderItems
  Payments
    18. Payment.Payments
    19. Payment.PaymentStatusHistory
  Logistics
    20. Shipping.Shipments
  Returns
    21. Returns.Returns
    22. Returns.ReturnItems
  Audit
    23. Admin.AuditLog
================================================================================
*/

USE ShopDB;
GO

/* ============================================================================
   گروه 1: Infrastructure & Reference Tables
   جداول پایه‌ای که بقیه به آن‌ها وابسته هستند
============================================================================ */
BEGIN TRANSACTION T_Infrastructure;
BEGIN TRY

/* ============================================================================
   01. Crm.Addresses
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : Single source of truth برای تمام آدرس‌های پستی.
             توسط Admin.Branches، Hr.Employees، Crm.Customers،
             Catalog.Suppliers و Sales.Orders استفاده می‌شود.
   Notes   :
     - Latitude / Longitude برای تحلیل‌های جغرافیایی آینده
     - PostalCode ده رقمی (استاندارد ایران) - اعتبارسنجی در Constraints
     - CreatedBy/UpdatedBy اینجا نیست چون آدرس‌ها ممکن است به‌صورت
       ناشناس (مثلاً ثبت‌نام مشتری) وارد شوند
============================================================================ */
CREATE TABLE Crm.Addresses (
    AddressID       INT             IDENTITY(1,1)   NOT NULL,
    AddressLine1    NVARCHAR(255)                   NOT NULL,
    AddressLine2    NVARCHAR(255)                       NULL,
    City            NVARCHAR(100)                   NOT NULL,
    StateProvince   NVARCHAR(100)                   NOT NULL,
    PostalCode      NVARCHAR(10)                        NULL,
    Country         NVARCHAR(100)                   NOT NULL  CONSTRAINT DF_Addresses_Country   DEFAULT N'ایران',
    Latitude        DECIMAL(10, 6)                      NULL,
    Longitude       DECIMAL(10, 6)                      NULL,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Addresses_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL
);

/* ============================================================================
   02. Admin.Branches
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : شعب / انبارهای فیزیکی.
             تمام Inventory، Orders و تخصیص کارمندان بر اساس شعبه است.
   Notes   :
     - ManagerID در زمان ایجاد NULL است؛ بعد از ایجاد Employees پر می‌شود.
     - FK از ManagerID به Employees در مرحله Constraints اضافه می‌شود.
     - BranchCode: شناسه کوتاه انسانی (مثلاً "TH-01")
============================================================================ */
CREATE TABLE Admin.Branches (
    BranchID        INT             IDENTITY(1,1)   NOT NULL,
    BranchName      NVARCHAR(200)                   NOT NULL,
    BranchCode      NVARCHAR(20)                    NOT NULL,
    AddressID       INT                                 NULL,
    PhoneNumber     NVARCHAR(20)                        NULL,
    Email           NVARCHAR(150)                       NULL,
    ManagerID       INT                                 NULL,   -- FK بعد از Employees اضافه می‌شود
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_Branches_IsActive   DEFAULT 1,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Branches_CreatedAt  DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL
);

/* ============================================================================
   03. Hr.Departments
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : واحدهای سازمانی (مثلاً فروش، انبار، IT).
             از self-referencing FK برای ساختار درختی بدون محدودیت عمق استفاده می‌کند.
   Notes   :
     - ManagerEmployeeID بعد از ایجاد Employees اضافه می‌شود.
     - BranchID NULL یعنی دپارتمان شرکتی (نه مختص یک شعبه).
============================================================================ */
CREATE TABLE Hr.Departments (
    DepartmentID        INT             IDENTITY(1,1)   NOT NULL,
    DepartmentName      NVARCHAR(150)                   NOT NULL,
    ParentDepartmentID  INT                                 NULL,
    BranchID            INT                                 NULL,
    ManagerEmployeeID   INT                                 NULL,   -- FK بعد از Employees اضافه می‌شود
    IsActive            BIT                             NOT NULL  CONSTRAINT DF_Departments_IsActive  DEFAULT 1,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Departments_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL
);

/* ============================================================================
   04. Hr.Employees
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : رکورد اصلی کارمندان.
             Self-referencing ManagerID برای نمودار سازمانی.
   Notes   :
     - Salary به صورت DECIMAL(18,2)؛ ارز پیش‌فرض ریال ایران
     - SalaryType: ماهانه در مقابل ساعتی
     - TerminationDate=NULL یعنی کارمند فعال است
============================================================================ */
CREATE TABLE Hr.Employees (
    EmployeeID          INT             IDENTITY(1,1)   NOT NULL,
    FirstName           NVARCHAR(100)                   NOT NULL,
    LastName            NVARCHAR(100)                   NOT NULL,
    NationalCode        NVARCHAR(10)                    NOT NULL,
    BirthDate           DATE                            NOT NULL,
    DepartmentID        INT                             NOT NULL,
    BranchID            INT                             NOT NULL,
    ManagerID           INT                                 NULL,
    AddressID           INT                                 NULL,
    Email               NVARCHAR(150)                   NOT NULL,
    PhoneNumber         NVARCHAR(11)                    NOT NULL,
    Salary              DECIMAL(18, 2)                  NOT NULL,
    SalaryType          NVARCHAR(10)                    NOT NULL  CONSTRAINT DF_Employees_SalaryType  DEFAULT N'Monthly',
    HireDate            DATE                            NOT NULL,
    TerminationDate     DATE                                NULL,
    JobTitle            NVARCHAR(100)                       NULL,
    Nationality         NVARCHAR(50)                    NOT NULL  CONSTRAINT DF_Employees_Nationality DEFAULT N'ایران',
    IsActive            BIT                             NOT NULL  CONSTRAINT DF_Employees_IsActive    DEFAULT 1,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Employees_CreatedAt   DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL,
    UpdatedBy           INT                                 NULL
);

    COMMIT TRANSACTION T_Infrastructure;
    PRINT N'[OK] Group 1 (Infrastructure) created. / گروه ۱ (زیرساخت) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Infrastructure;
    PRINT N'[ERROR] Group 1 (Infrastructure): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 2: Customer & Loyalty
============================================================================ */
BEGIN TRANSACTION T_Customer;
BEGIN TRY

/* ============================================================================
   05. Crm.Customers
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : حساب‌های مشتریان ثبت‌شده.
   Notes   :
     - LoyaltyPoints NOT NULL DEFAULT 0 (هرگز منفی نمی‌شود - CK در Constraints)
     - CustomerTier از LoyaltyPoints مشتق می‌شود اما برای کوئری سریع ذخیره می‌شود
     - CustomerType: B2C (Individual) در مقابل B2B (Corporate)
============================================================================ */
CREATE TABLE Crm.Customers (
    CustomerID      INT             IDENTITY(1,1)   NOT NULL,
    FirstName       NVARCHAR(100)                   NOT NULL,
    LastName        NVARCHAR(100)                   NOT NULL,
    NationalCode    NVARCHAR(10)                        NULL,
    CompanyName     NVARCHAR(255)                       NULL,   -- برای مشتریان B2B
    CustomerType    NVARCHAR(15)                    NOT NULL  CONSTRAINT DF_Customers_Type     DEFAULT N'Individual',
    AddressID       INT                                 NULL,
    BirthDate       DATE                                NULL,
    Email           NVARCHAR(150)                   NOT NULL,
    PhoneNumber     NVARCHAR(11)                    NOT NULL,
    LoyaltyPoints   INT                             NOT NULL  CONSTRAINT DF_Customers_Points   DEFAULT 0,
    CustomerTier    NVARCHAR(20)                    NOT NULL  CONSTRAINT DF_Customers_Tier     DEFAULT N'Bronze',
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_Customers_IsActive DEFAULT 1,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Customers_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL,
    CreatedBy       INT                                 NULL,
    UpdatedBy       INT                                 NULL
);

/* ============================================================================
   06. Crm.CustomerActivity
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : لاگ رویدادهای رفتار مشتری (سبک و Append-only).
             برای تحلیل ریزش، موتور پیشنهاد و بازاریابی.
   Notes   :
     - ActivityType محدود به مقادیر مشخص (CK در Constraints)
     - IPAddress برای تشخیص تقلب (IPv6 = حداکثر 45 کاراکتر)
     - هرگز به‌روزرسانی نمی‌شود (Immutable)
     - BIGINT برای ActivityID چون حجم بالاست
============================================================================ */
CREATE TABLE Crm.CustomerActivity (
    ActivityID      BIGINT          IDENTITY(1,1)   NOT NULL,
    CustomerID      INT                             NOT NULL,
    ActivityType    NVARCHAR(30)                    NOT NULL,
    ReferenceID     INT                                 NULL,   -- OrderID، ProductID و غیره
    IPAddress       NVARCHAR(45)                        NULL,
    UserAgent       NVARCHAR(500)                       NULL,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_CustActivity_CreatedAt DEFAULT SYSDATETIME()
);

    COMMIT TRANSACTION T_Customer;
    PRINT N'[OK] Group 2 (Customer) created. / گروه ۲ (مشتری) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Customer;
    PRINT N'[ERROR] Group 2 (Customer): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 3: Product Catalogue
============================================================================ */
BEGIN TRANSACTION T_Catalog;
BEGIN TRY

/* ============================================================================
   07. Catalog.Categories
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : دسته‌بندی محصولات با عمق نامحدود (Adjacency List).
   Notes   :
     - SortOrder: ترتیب نمایش در فروشگاه
     - Slug: شناسه URL-friendly (مثلاً "mobile-phones")
============================================================================ */
CREATE TABLE Catalog.Categories (
    CategoryID          INT             IDENTITY(1,1)   NOT NULL,
    CategoryName        NVARCHAR(255)                   NOT NULL,
    Slug                NVARCHAR(255)                       NULL,
    ParentCategoryID    INT                                 NULL,
    Description         NVARCHAR(500)                       NULL,
    ImagePath           NVARCHAR(500)                       NULL,
    SortOrder           INT                             NOT NULL  CONSTRAINT DF_Categories_Sort     DEFAULT 0,
    IsActive            BIT                             NOT NULL  CONSTRAINT DF_Categories_IsActive DEFAULT 1,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Categories_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL,
    UpdatedBy           INT                                 NULL
);

/* ============================================================================
   08. Catalog.Suppliers
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : اطلاعات اصلی تامین‌کنندگان / فروشندگان.
   Notes   :
     - TaxCode: کد اقتصادی ایران
     - Rating (1-5): ارزیابی داخلی تامین‌کننده
     - LeadTimeDays: میانگین روزهای تحویل از PO
============================================================================ */
CREATE TABLE Catalog.Suppliers (
    SupplierID      INT             IDENTITY(1,1)   NOT NULL,
    CompanyName     NVARCHAR(255)                   NOT NULL,
    PhoneNumber     NVARCHAR(20)                    NOT NULL,
    Email           NVARCHAR(255)                   NOT NULL,
    AddressID       INT                                 NULL,
    ContactPerson   NVARCHAR(255)                       NULL,
    Website         NVARCHAR(255)                       NULL,
    TaxCode         NVARCHAR(11)                        NULL,
    Rating          TINYINT                             NULL,
    LeadTimeDays    SMALLINT                            NULL,
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_Suppliers_IsActive  DEFAULT 1,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Suppliers_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL,
    CreatedBy       INT                                 NULL,
    UpdatedBy       INT                                 NULL
);

/* ============================================================================
   09. Catalog.Products
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : کاتالوگ اصلی محصولات.
   Notes   :
     - CostPrice: قیمت تمام‌شده برای محاسبه سود ناخالص هر خط سفارش
     - Weight (kg): برای تخمین هزینه ارسال
     - MinStockLevel: حد بازسفارش جهانی؛ Inventory.ReorderLevel این را per-شعبه override می‌کند
     - StockQuantity عمداً حذف شده — موجودی در Inventory.Inventory ذخیره می‌شود
     - Barcode به صورت NVARCHAR برای پشتیبانی از EAN-13، QR و غیره
============================================================================ */
CREATE TABLE Catalog.Products (
    ProductID       INT             IDENTITY(1,1)   NOT NULL,
    ProductName     NVARCHAR(255)                   NOT NULL,
    CategoryID      INT                             NOT NULL,
    SupplierID      INT                             NOT NULL,
    SKU             NVARCHAR(100)                       NULL,
    Barcode         NVARCHAR(50)                        NULL,
    Brand           NVARCHAR(100)                       NULL,
    Description     NVARCHAR(2000)                      NULL,
    ImagePath       NVARCHAR(500)                       NULL,
    Price           DECIMAL(18, 2)                  NOT NULL,
    CostPrice       DECIMAL(18, 2)                  NOT NULL,
    Weight          DECIMAL(8, 3)                       NULL,
    MinStockLevel   INT                             NOT NULL  CONSTRAINT DF_Products_MinStock  DEFAULT 0,
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_Products_IsActive  DEFAULT 1,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Products_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL,
    CreatedBy       INT                                 NULL,
    UpdatedBy       INT                                 NULL
);

/* ============================================================================
   10. Catalog.ProductPriceHistory
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : دفتر ثابت تمام تغییرات قیمت.
             برای تحلیل سری زمانی قیمت و حسابرسی.
   Notes   :
     - فقط INSERT — هرگز Update یا Delete نمی‌شود
     - EffectiveFrom / EffectiveTo: جستجوی قیمت در یک نقطه زمانی خاص
============================================================================ */
CREATE TABLE Catalog.ProductPriceHistory (
    HistoryID       INT             IDENTITY(1,1)   NOT NULL,
    ProductID       INT                             NOT NULL,
    OldPrice        DECIMAL(18, 2)                  NOT NULL,
    NewPrice        DECIMAL(18, 2)                  NOT NULL,
    EffectiveFrom   DATETIME2(0)                    NOT NULL  CONSTRAINT DF_PriceHistory_From DEFAULT SYSDATETIME(),
    EffectiveTo     DATETIME2(0)                        NULL,
    ChangedBy       INT                                 NULL,
    ChangeReason    NVARCHAR(500)                       NULL
);

    COMMIT TRANSACTION T_Catalog;
    PRINT N'[OK] Group 3 (Catalog) created. / گروه ۳ (کاتالوگ) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Catalog;
    PRINT N'[ERROR] Group 3 (Catalog): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 4: Inventory Management
============================================================================ */
BEGIN TRANSACTION T_Inventory;
BEGIN TRY

/* ============================================================================
   11. Inventory.Inventory
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : سطح موجودی per-شعبه.
             یک ردیف برای هر جفت (Branch, Product) — با Unique Constraint.
   Notes   :
     - QuantityAvailable = QuantityOnHand - QuantityReserved
       (در لایه Application یا View محاسبه می‌شود)
     - ReorderLevel به ازای این شعبه، Products.MinStockLevel را override می‌کند
============================================================================ */
CREATE TABLE Inventory.Inventory (
    InventoryID         INT             IDENTITY(1,1)   NOT NULL,
    BranchID            INT                             NOT NULL,
    ProductID           INT                             NOT NULL,
    QuantityOnHand      INT                             NOT NULL  CONSTRAINT DF_Inventory_OnHand    DEFAULT 0,
    QuantityReserved    INT                             NOT NULL  CONSTRAINT DF_Inventory_Reserved  DEFAULT 0,
    ReorderLevel        INT                             NOT NULL  CONSTRAINT DF_Inventory_Reorder   DEFAULT 10,
    LastUpdated         DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Inventory_Updated   DEFAULT SYSDATETIME()
);

/* ============================================================================
   12. Inventory.InventoryTransactions
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : دفتر Append-only تمام جابجایی‌های موجودی.
             SUM(QuantityChange) per InventoryID همیشه برابر
             Inventory.QuantityOnHand است (اصل Double-Entry).
   Notes   :
     - QuantityChange: مثبت = ورود، منفی = خروج
     - TransactionType معنای ReferenceID را تعیین می‌کند:
         Sale       -> OrderID
         Purchase   -> (SupplierOrderID - جدول آینده)
         Return     -> ReturnID
         Adjustment -> NULL (تصحیح دستی)
         Transfer   -> InventoryID مقصد
============================================================================ */
CREATE TABLE Inventory.InventoryTransactions (
    TransactionID       INT             IDENTITY(1,1)   NOT NULL,
    InventoryID         INT                             NOT NULL,
    QuantityChange      INT                             NOT NULL,
    TransactionType     NVARCHAR(20)                    NOT NULL,
    ReferenceID         INT                                 NULL,
    Note                NVARCHAR(500)                       NULL,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_InvTx_CreatedAt DEFAULT SYSDATETIME(),
    CreatedBy           INT                                 NULL
);

    COMMIT TRANSACTION T_Inventory;
    PRINT N'[OK] Group 4 (Inventory) created. / گروه ۴ (انبار) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Inventory;
    PRINT N'[ERROR] Group 4 (Inventory): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 5: Promotions / Marketing
============================================================================ */
BEGIN TRANSACTION T_Marketing;
BEGIN TRY

/* ============================================================================
   13. Marketing.Coupons
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : تعریف کوپن‌های تخفیف.
   Notes   :
     - DiscountType 'Percent': DiscountValue درصد است (0-100)
     - DiscountType 'Fixed':   DiscountValue مبلغ مطلق است
     - MaxDiscount: سقف صرفه‌جویی برای کوپن‌های درصدی
     - MaxUsage=NULL یعنی بدون محدودیت استفاده
============================================================================ */
CREATE TABLE Marketing.Coupons (
    CouponID            INT             IDENTITY(1,1)   NOT NULL,
    Code                NVARCHAR(50)                    NOT NULL,
    DiscountType        NVARCHAR(10)                    NOT NULL,
    DiscountValue       DECIMAL(18, 2)                  NOT NULL,
    MinOrderAmount      DECIMAL(18, 2)                      NULL,
    MaxDiscount         DECIMAL(18, 2)                      NULL,
    StartDate           DATE                            NOT NULL,
    EndDate             DATE                            NOT NULL,
    MaxUsage            INT                                 NULL,
    MaxUsagePerUser     INT                             NOT NULL  CONSTRAINT DF_Coupons_PerUser  DEFAULT 1,
    UsageCount          INT                             NOT NULL  CONSTRAINT DF_Coupons_Usage    DEFAULT 0,
    IsActive            BIT                             NOT NULL  CONSTRAINT DF_Coupons_IsActive DEFAULT 1,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Coupons_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL
);

/* ============================================================================
   14. Marketing.CouponUsage
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : جدول junction — کدام مشتری از کدام کوپن در کدام سفارش استفاده کرد.
             برای اعمال محدودیت استفاده per-user.
   Notes   :
     - OrderID در زمان ایجاد NULL است؛ FK به Orders بعداً اضافه می‌شود
============================================================================ */
CREATE TABLE Marketing.CouponUsage (
    UsageID         INT             IDENTITY(1,1)   NOT NULL,
    CouponID        INT                             NOT NULL,
    CustomerID      INT                             NOT NULL,
    OrderID         INT                                 NULL,   -- FK بعد از Orders اضافه می‌شود
    DiscountAmount  DECIMAL(18, 2)                  NOT NULL,
    UsedAt          DATETIME2(0)                    NOT NULL  CONSTRAINT DF_CouponUsage_UsedAt DEFAULT SYSDATETIME()
);

    COMMIT TRANSACTION T_Marketing;
    PRINT N'[OK] Group 5 (Marketing) created. / گروه ۵ (بازاریابی) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Marketing;
    PRINT N'[ERROR] Group 5 (Marketing): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 6: Order Lifecycle
============================================================================ */
BEGIN TRANSACTION T_Sales;
BEGIN TRY

/* ============================================================================
   15. Sales.Orders
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : هدر سفارش — یک ردیف برای هر تراکنش مشتری.
   Notes   :
     - ستون‌های خلاصه مالی (TotalAmount، TaxAmount و غیره) برای Performance ذخیره می‌شوند
     - CouponID به کوپن اعمال‌شده اشاره می‌کند (NULL-able)
     - OrderSource: کانال جذب برای تحلیل بازاریابی
============================================================================ */
CREATE TABLE Sales.Orders (
    OrderID             INT             IDENTITY(1,1)   NOT NULL,
    CustomerID          INT                             NOT NULL,
    EmployeeID          INT                             NOT NULL,
    BranchID            INT                             NOT NULL,
    ShippingAddressID   INT                                 NULL,
    BillingAddressID    INT                                 NULL,
    CouponID            INT                                 NULL,
    OrderDate           DATETIME2(0)                    NOT NULL,
    OrderStatus         NVARCHAR(30)                    NOT NULL  CONSTRAINT DF_Orders_Status   DEFAULT N'در انتظار پرداخت',
    OrderSource         NVARCHAR(20)                    NOT NULL  CONSTRAINT DF_Orders_Source   DEFAULT N'InStore',
    SubTotalAmount      DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_Orders_SubTotal DEFAULT 0,
    DiscountAmount      DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_Orders_Discount DEFAULT 0,
    TaxAmount           DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_Orders_Tax      DEFAULT 0,
    ShippingCost        DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_Orders_Shipping DEFAULT 0,
    FinalAmount         DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_Orders_Final    DEFAULT 0,
    Note                NVARCHAR(1000)                      NULL,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Orders_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL,
    UpdatedBy           INT                                 NULL
);

/* ============================================================================
   16. Sales.OrderStatusHistory
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : لاگ غیرقابل تغییر هر انتقال وضعیت سفارش.
             برای ردیابی SLA (مثلاً میانگین زمان از "پرداخت شده" تا "ارسال شده").
============================================================================ */
CREATE TABLE Sales.OrderStatusHistory (
    HistoryID       INT             IDENTITY(1,1)   NOT NULL,
    OrderID         INT                             NOT NULL,
    OldStatus       NVARCHAR(30)                        NULL,
    NewStatus       NVARCHAR(30)                    NOT NULL,
    ChangedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_OSH_ChangedAt DEFAULT SYSDATETIME(),
    ChangedBy       INT                                 NULL,
    Note            NVARCHAR(500)                       NULL
);

/* ============================================================================
   17. Sales.OrderItems
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : آیتم‌های خط سفارش.
   Notes   :
     - UnitPrice: قیمت در زمان فروش (snapshot از Products.Price) — بحرانی است
     - LineTotal = (Qty * UnitPrice) - Discount (در لایه Application محاسبه می‌شود)
     - یک محصول فقط یک بار می‌تواند در یک سفارش ظاهر شود (UQ Constraint)
============================================================================ */
CREATE TABLE Sales.OrderItems (
    OrderItemID     INT             IDENTITY(1,1)   NOT NULL,
    OrderID         INT                             NOT NULL,
    ProductID       INT                             NOT NULL,
    Qty             INT                             NOT NULL,
    UnitPrice       DECIMAL(18, 2)                  NOT NULL,
    CostPrice       DECIMAL(18, 2)                  NOT NULL,   -- snapshot برای محاسبه سود
    Discount        DECIMAL(18, 2)                  NOT NULL  CONSTRAINT DF_OI_Discount  DEFAULT 0,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_OI_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL,
    CreatedBy       INT                                 NULL,
    UpdatedBy       INT                                 NULL
);

    COMMIT TRANSACTION T_Sales;
    PRINT N'[OK] Group 6 (Sales) created. / گروه ۶ (فروش) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Sales;
    PRINT N'[ERROR] Group 6 (Sales): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 7: Payments
============================================================================ */
BEGIN TRANSACTION T_Payment;
BEGIN TRY

/* ============================================================================
   18. Payment.Payments
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : یک سفارش می‌تواند چندین رکورد پرداخت داشته باشد
             (مثلاً پرداخت اقساطی، روش‌های پرداخت ترکیبی).
   Notes   :
     - TransactionID: شماره مرجع درگاه پرداخت
     - GatewayResponse: JSON خام از درگاه پرداخت برای Debug و اعتراض
============================================================================ */
CREATE TABLE Payment.Payments (
    PaymentID           INT             IDENTITY(1,1)   NOT NULL,
    OrderID             INT                             NOT NULL,
    PaymentDate         DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Payments_Date    DEFAULT SYSDATETIME(),
    Amount              DECIMAL(18, 2)                  NOT NULL,
    PaymentMethod       NVARCHAR(30)                    NOT NULL,
    TransactionID       NVARCHAR(100)                       NULL,
    GatewayResponse     NVARCHAR(MAX)                       NULL,
    IsSuccessful        BIT                             NOT NULL  CONSTRAINT DF_Payments_Success DEFAULT 1,
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Payments_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL,
    UpdatedBy           INT                                 NULL
);

/* ============================================================================
   19. Payment.PaymentStatusHistory
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : ردیابی چرخه حیات پرداخت (Pending → Processing → Settled / Failed).
             برای تطابق و حل اختلاف ضروری است.
   اصلاح: نام از PaymentstatusHistory به PaymentStatusHistory تصحیح شد
============================================================================ */
CREATE TABLE Payment.PaymentStatusHistory (
    HistoryID       INT             IDENTITY(1,1)   NOT NULL,
    PaymentID       INT                             NOT NULL,
    OldStatus       NVARCHAR(30)                        NULL,
    NewStatus       NVARCHAR(30)                    NOT NULL,
    ChangedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_PSH_ChangedAt DEFAULT SYSDATETIME(),
    ChangedBy       INT                                 NULL,
    Note            NVARCHAR(500)                       NULL
);

    COMMIT TRANSACTION T_Payment;
    PRINT N'[OK] Group 7 (Payment) created. / گروه ۷ (پرداخت) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Payment;
    PRINT N'[ERROR] Group 7 (Payment): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 8: Logistics, Returns & Audit
============================================================================ */
BEGIN TRANSACTION T_Logistics;
BEGIN TRY

/* ============================================================================
   20. Shipping.Shipments
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : رکوردهای تحویل برای سفارشات.
             یک سفارش ممکن است چندین Shipment داشته باشد (تکمیل جزئی).
   Notes   :
     - ShippingMethod: نام پیک یا روش (مثلاً Post، Tipax، MotorPeik)
     - ShippingCost: مبلغ واقعی (ممکن است با Orders.ShippingCost که تخمینی است متفاوت باشد)
============================================================================ */
CREATE TABLE Shipping.Shipments (
    ShipmentID          INT             IDENTITY(1,1)   NOT NULL,
    OrderID             INT                             NOT NULL,
    ShippedDate         DATE                            NOT NULL,
    EstDeliveryDate     DATE                                NULL,
    DeliveryDate        DATE                                NULL,
    TrackingCode        NVARCHAR(255)                       NULL,
    ShippingMethod      NVARCHAR(100)                       NULL,
    ShippingCost        DECIMAL(18, 2)                      NULL,
    ShippingStatus      NVARCHAR(30)                    NOT NULL  CONSTRAINT DF_Shipments_Status DEFAULT N'در حال ارسال',
    CreatedAt           DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Shipments_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt           DATETIME2(0)                        NULL,
    CreatedBy           INT                                 NULL,
    UpdatedBy           INT                                 NULL
);

/* ============================================================================
   21. Returns.Returns
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : هدر درخواست مرجوعی / استرداد.
   Notes   :
     - RefundMethod باید تا حد امکان با روش پرداخت اصلی مطابقت داشته باشد
     - ApprovedBy به کارمندی که مرجوعی را تأیید کرده اشاره دارد
============================================================================ */
CREATE TABLE Returns.Returns (
    ReturnID        INT             IDENTITY(1,1)   NOT NULL,
    OrderID         INT                             NOT NULL,
    CustomerID      INT                             NOT NULL,
    BranchID        INT                             NOT NULL,   -- [FA] برای گزارش مرجوعی به تفکیک شعبه | [EN] Needed for branch-level return reporting in DWH
    ReturnDate      DATE                            NOT NULL,
    Reason          NVARCHAR(500)                       NULL,
    Status          NVARCHAR(30)                    NOT NULL  CONSTRAINT DF_Returns_Status DEFAULT N'در انتظار بررسی',
    RefundAmount    DECIMAL(18, 2)                      NULL,
    RefundMethod    NVARCHAR(30)                        NULL,
    ApprovedBy      INT                                 NULL,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Returns_CreatedAt DEFAULT SYSDATETIME(),
    UpdatedAt       DATETIME2(0)                        NULL,
    CreatedBy       INT                                 NULL
);

/* ============================================================================
   22. Returns.ReturnItems
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : آیتم‌های خط درخواست مرجوعی.
   Notes   :
     - Condition: وضعیت فیزیکی کالای مرجوعی
     - RestockFlag: آیا کالا باید به موجودی برگردد
============================================================================ */
CREATE TABLE Returns.ReturnItems (
    ReturnItemID    INT             IDENTITY(1,1)   NOT NULL,
    ReturnID        INT                             NOT NULL,
    ProductID       INT                             NOT NULL,
    Qty             INT                             NOT NULL,
    RefundAmount    DECIMAL(18, 2)                  NOT NULL,
    Condition       NVARCHAR(20)                        NULL,
    RestockFlag     BIT                             NOT NULL  CONSTRAINT DF_RI_Restock DEFAULT 0,
    CreatedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_RI_CreatedAt DEFAULT SYSDATETIME()
);

/* ============================================================================
   23. Admin.AuditLog
   ─────────────────────────────────────────────────────────────────────────────
   Purpose : دنباله حسابرسی مرکزی Append-only برای تمام جداول حساس.
             توسط Trigger های AFTER INSERT/UPDATE/DELETE پر می‌شود.
   Notes   :
     - BIGINT primary key: جداول Audit سریع رشد می‌کنند
     - OldValue / NewValue به صورت JSON (NVARCHAR(MAX)) برای انعطاف
     - IPAddress از IPv6 پشتیبانی می‌کند (حداکثر 45 کاراکتر)
     - هرگز به‌روزرسانی یا حذف نمی‌شود (الزام قانونی)
============================================================================ */
CREATE TABLE Admin.AuditLog (
    LogID           BIGINT          IDENTITY(1,1)   NOT NULL,
    TableName       NVARCHAR(100)                   NOT NULL,
    RecordID        INT                             NOT NULL,
    ActionType      NVARCHAR(10)                    NOT NULL,
    OldValue        NVARCHAR(MAX)                       NULL,
    NewValue        NVARCHAR(MAX)                       NULL,
    ChangedAt       DATETIME2(0)                    NOT NULL  CONSTRAINT DF_Audit_ChangedAt DEFAULT SYSDATETIME(),
    ChangedBy       INT                                 NULL,
    IPAddress       NVARCHAR(45)                        NULL,
    SessionID       NVARCHAR(100)                       NULL
);









    COMMIT TRANSACTION T_Logistics;
    PRINT N'[OK] Group 8 (Logistics/Returns/Audit) created. / گروه ۸ (ارسال/مرجوعی/حسابرسی) ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Logistics;
    PRINT N'[ERROR] Group 8 (Logistics/Returns/Audit): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

PRINT N'';
PRINT N'================================================';
PRINT N'[OK] ShopDB v5.0 - All 23 tables created successfully. / 23 جدول با موفقیت ایجاد شدند.';
PRINT N'================================================';
GO

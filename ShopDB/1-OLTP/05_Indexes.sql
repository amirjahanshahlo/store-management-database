

/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 05_Indexes.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد تمام Index های غیر-PK روی دیتابیس OLTP.
       هر گروه در یک TRY/CATCH + Transaction جداگانه اجرا می‌شود
       تا در صورت خطا، بقیه گروه‌ها متاثر نشوند.
  [EN] Creates all non-PK indexes on the OLTP database.
       Each group runs in its own TRY/CATCH + Transaction
       to isolate failures between index groups.
--------------------------------------------------------------------------------
  [FA] قرارداد نام‌گذاری:
       IX_  = Index معمولی (Non-Clustered)
       UX_  = Unique Index (در صورتی که از Constraint پوشش داده نشود)
  [EN] Naming Convention:
       IX_  = Non-Clustered Index (standard)
       UX_  = Unique Index (not covered by a constraint)

  [FA] پیش‌نیاز اجرا: 01_Create_Database.sql, 02_Tables.sql, 03_Constraints.sql
  [EN] Execution prerequisite: 01_Create_Database.sql, 02_Tables.sql, 03_Constraints.sql
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- GROUP 1: Infrastructure (Addresses, Branches, Employees)
-- [FA] زیرساخت: آدرس‌ها، شعب، کارمندان
-- ============================================================
BEGIN TRANSACTION T_IX_Infra;
BEGIN TRY

    -- [FA] جستجوی مشتری بر اساس شهر
    -- [EN] Customer lookup by city
    CREATE INDEX IX_Addresses_City
        ON Crm.Addresses (City);

    -- [FA] جستجو بر اساس کد پستی
    -- [EN] Lookup by postal code
    CREATE INDEX IX_Addresses_PostalCode
        ON Crm.Addresses (PostalCode);

    -- [FA] لینک شعبه به آدرس
    -- [EN] Branch to address relationship
    CREATE INDEX IX_Branches_AddressID
        ON Admin.Branches (AddressID);

    -- [FA] کارمندان یک دپارتمان خاص
    -- [EN] Filter employees by department
    CREATE INDEX IX_Employees_DepartmentID
        ON Hr.Employees (DepartmentID);

    -- [FA] کارمندان یک شعبه خاص
    -- [EN] Filter employees by branch
    CREATE INDEX IX_Employees_BranchID
        ON Hr.Employees (BranchID);

    COMMIT TRANSACTION T_IX_Infra;
    PRINT N'[OK] Group 1 - Infrastructure indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Infra;
    PRINT N'[ERROR] Group 1 - Infrastructure: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 2: Customer (Customers, CustomerActivity)
-- [FA] مشتریان و رفتار مشتری
-- ============================================================
BEGIN TRANSACTION T_IX_Customer;
BEGIN TRY

    -- [FA] لینک مشتری به آدرس
    -- [EN] Customer to address relationship
    CREATE INDEX IX_Customers_AddressID
        ON Crm.Customers (AddressID);

    -- [FA] Composite Index: رفتار مشتری بر اساس نوع فعالیت + تاریخ
    -- [EN] Composite: customer activity by type sorted by date desc
    CREATE INDEX IX_CustomerActivity_Customer_Date
        ON Crm.CustomerActivity (CustomerID, ActivityType DESC);

    -- [FA] فیلتر بر اساس نوع فعالیت
    -- [EN] Filter activity by type
    CREATE INDEX IX_CustomerActivity_Type
        ON Crm.CustomerActivity (ActivityType);

    COMMIT TRANSACTION T_IX_Customer;
    PRINT N'[OK] Group 2 - Customer indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Customer;
    PRINT N'[ERROR] Group 2 - Customer: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 3: Catalog (Categories, Products, PriceHistory)
-- [FA] کاتالوگ محصولات
-- ============================================================
BEGIN TRANSACTION T_IX_Catalog;
BEGIN TRY

    -- [FA] دسته‌بندی‌های زیرشاخه
    -- [EN] Sub-category lookup
    CREATE INDEX IX_Categories_ParentCategoryID
        ON Catalog.Categories (ParentCategoryID);

    -- [FA] محصولات یک دسته‌بندی
    -- [EN] Products by category
    CREATE INDEX IX_Products_CategoryID
        ON Catalog.Products (CategoryID);

    -- [FA] محصولات یک تامین‌کننده
    -- [EN] Products by supplier
    CREATE INDEX IX_Products_SupplierID
        ON Catalog.Products (SupplierID);

    -- [FA] جستجوی محصول بر اساس نام
    -- [EN] Full product name search
    CREATE INDEX IX_Products_Name
        ON Catalog.Products (ProductName);

    -- [FA] آخرین قیمت محصول (DESC برای خواندن سریع آخرین رکورد)
    -- [EN] Latest price per product (DESC for fast last-record reads)
    CREATE INDEX IX_ProductPriceHistory_Product_Date
        ON Catalog.ProductPriceHistory (ProductID, HistoryID DESC);

    COMMIT TRANSACTION T_IX_Catalog;
    PRINT N'[OK] Group 3 - Catalog indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Catalog;
    PRINT N'[ERROR] Group 3 - Catalog: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 4: Inventory (Inventory, InventoryTransactions)
-- [FA] انبار و تراکنش‌های موجودی
-- ============================================================
BEGIN TRANSACTION T_IX_Inventory;
BEGIN TRY

    -- [FA] موجودی یک شعبه خاص
    -- [EN] Inventory per branch
    CREATE INDEX IX_Inventory_BranchID
        ON Inventory.Inventory (BranchID);

    -- [FA] گزارش تراکنش‌های انبار بر اساس تاریخ
    -- [EN] Inventory transaction report sorted by date
    CREATE INDEX IX_InventoryTransactions_Date
        ON Inventory.InventoryTransactions (TransactionID DESC);

    -- [FA] فیلتر بر اساس نوع تراکنش (SALE / RETURN / RESTOCK)
    -- [EN] Filter by transaction type
    CREATE INDEX IX_InventoryTransactions_Type
        ON Inventory.InventoryTransactions (TransactionType);

    COMMIT TRANSACTION T_IX_Inventory;
    PRINT N'[OK] Group 4 - Inventory indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Inventory;
    PRINT N'[ERROR] Group 4 - Inventory: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 5: Marketing (Coupons, CouponUsage)
-- [FA] کوپن‌ها و استفاده از تخفیف
-- ============================================================
BEGIN TRANSACTION T_IX_Marketing;
BEGIN TRY

    -- [FA] بررسی اعتبار کوپن: تاریخ انقضا + وضعیت فعال
    --      INCLUDE برای پوشش کامل کوئری بدون نیاز به Key Lookup
    -- [EN] Coupon validity check: expiry date + active status
    --      INCLUDE columns for covering index (avoids Key Lookup)
    CREATE INDEX IX_Coupons_ExpiryDate
        ON Marketing.Coupons (EndDate)
        INCLUDE (IsActive, UsageCount, MaxUsage);

    CREATE INDEX IX_CouponUsage_CustomerID
        ON Marketing.CouponUsage (CustomerID);

    CREATE INDEX IX_CouponUsage_CouponID
        ON Marketing.CouponUsage (CouponID);

    CREATE INDEX IX_CouponUsage_OrderID
        ON Marketing.CouponUsage (OrderID);

    COMMIT TRANSACTION T_IX_Marketing;
    PRINT N'[OK] Group 5 - Marketing indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Marketing;
    PRINT N'[ERROR] Group 5 - Marketing: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 6: Sales (Orders, OrderItems, OrderStatusHistory)
-- [FA] سفارشات — پرکاربردترین بخش سیستم
-- ============================================================
BEGIN TRANSACTION T_IX_Sales;
BEGIN TRY

    -- [FA] پرکاربردترین Index پروژه:
    --      سفارشات یک مشتری مرتب‌شده بر اساس تاریخ (جدیدترین اول)
    -- [EN] Most critical index in the project:
    --      Customer orders sorted by date descending
    CREATE INDEX IX_Orders_Customer_Date
        ON Sales.Orders (CustomerID, OrderDate DESC);

    -- [FA] فیلتر بر اساس وضعیت سفارش (Pending / Shipped / Delivered)
    -- [EN] Filter orders by status
    CREATE INDEX IX_Orders_Status
        ON Sales.Orders (OrderStatus);

    -- [FA] گزارشات بازه زمانی فروش
    -- [EN] Date-range sales reports
    CREATE INDEX IX_Orders_OrderDate
        ON Sales.Orders (OrderDate DESC);

    -- [FA] سفارشات یک شعبه
    -- [EN] Orders per branch
    CREATE INDEX IX_Orders_BranchID
        ON Sales.Orders (BranchID);

    -- [FA] آیتم‌های یک سفارش
    -- [EN] Items belonging to an order
    CREATE INDEX IX_OrderItems_OrderID
        ON Sales.OrderItems (OrderID);

    -- [FA] آیتم‌های یک محصول (برای گزارش فروش محصول)
    -- [EN] Order items by product (for product sales reports)
    CREATE INDEX IX_OrderItems_ProductID
        ON Sales.OrderItems (ProductID);

    -- [FA] تاریخچه وضعیت یک سفارش
    -- [EN] Status history for a specific order
    CREATE INDEX IX_OrderStatusHistory_Order
        ON Sales.OrderStatusHistory (OrderID, ChangedAt DESC);

    COMMIT TRANSACTION T_IX_Sales;
    PRINT N'[OK] Group 6 - Sales indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Sales;
    PRINT N'[ERROR] Group 6 - Sales: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 7: Payment (Payments, PaymentStatusHistory)
-- [FA] پرداخت‌ها
-- ============================================================
BEGIN TRANSACTION T_IX_Payment;
BEGIN TRY

    -- [FA] پرداخت‌های یک سفارش
    -- [EN] Payments linked to an order
    CREATE INDEX IX_Payments_OrderID
        ON Payment.Payments (OrderID);

    -- [FA] فیلتر بر اساس روش پرداخت (Card / Cash / Online)
    -- [EN] Filter by payment method
    CREATE INDEX IX_Payments_Method
        ON Payment.Payments (PaymentMethod);

    -- [FA] گزارشات پرداخت بر اساس تاریخ
    -- [EN] Payment reports by date
    CREATE INDEX IX_Payments_Date
        ON Payment.Payments (PaymentDate DESC);

    -- [FA] تاریخچه وضعیت یک پرداخت
    -- [EN] Status history for a specific payment
    CREATE INDEX IX_PaymentStatusHistory_Payment
        ON Payment.PaymentStatusHistory (PaymentID, ChangedAt DESC);

    COMMIT TRANSACTION T_IX_Payment;
    PRINT N'[OK] Group 7 - Payment indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Payment;
    PRINT N'[ERROR] Group 7 - Payment: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- GROUP 8: Logistics, Returns, Audit
-- [FA] لجستیک، مرجوعی، و لاگ سیستم
-- ============================================================
BEGIN TRANSACTION T_IX_Logistics;
BEGIN TRY

    -- [FA] ارسال‌های یک سفارش
    -- [EN] Shipments for an order
    CREATE INDEX IX_Shipments_OrderID
        ON Shipping.Shipments (OrderID);

    -- [FA] فیلتر ارسال بر اساس وضعیت
    -- [EN] Filter shipments by status
    CREATE INDEX IX_Shipments_Status
        ON Shipping.Shipments (ShippingStatus);

    -- [FA] گزارشات ارسال بر اساس تاریخ
    -- [EN] Shipment reports by date
    CREATE INDEX IX_Shipments_Date
        ON Shipping.Shipments (ShippedDate DESC);

    -- [FA] مرجوعی‌های یک سفارش
    -- [EN] Returns linked to an order
    CREATE INDEX IX_Returns_OrderID
        ON Returns.Returns (OrderID);

    -- [FA] مرجوعی‌های یک مشتری
    -- [EN] Returns by customer
    CREATE INDEX IX_Returns_CustomerID
        ON Returns.Returns (CustomerID);

    -- [FA] مرجوعی‌های یک شعبه (برای گزارش نرخ مرجوعی به تفکیک شعبه)
    -- [EN] Returns by branch (for branch-level return-rate reporting)
    CREATE INDEX IX_Returns_BranchID
        ON Returns.Returns (BranchID);

    -- [FA] گزارشات مرجوعی بر اساس تاریخ
    -- [EN] Return reports by date
    CREATE INDEX IX_Returns_Date
        ON Returns.Returns (ReturnDate DESC);

    -- [FA] آیتم‌های مرجوعی
    -- [EN] Items in a return
    CREATE INDEX IX_ReturnItems_ReturnID
        ON Returns.ReturnItems (ReturnID);

    CREATE INDEX IX_ReturnItems_ProductID
        ON Returns.ReturnItems (ProductID);

    -- [FA] Audit Log: جستجوی تغییرات یک جدول/رکورد خاص
    -- [EN] Audit Log: lookup changes for a specific table/record
    CREATE INDEX IX_AuditLog_Table_Record
        ON Admin.AuditLog (TableName, RecordID);

    -- [FA] Audit Log: جستجوی لاگ‌ها بر اساس تاریخ
    -- [EN] Audit Log: filter by date
    CREATE INDEX IX_AuditLog_Date
        ON Admin.AuditLog (ChangedAt DESC);

    COMMIT TRANSACTION T_IX_Logistics;
    PRINT N'[OK] Group 8 - Logistics / Returns / Audit indexes created.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_IX_Logistics;
    PRINT N'[ERROR] Group 8 - Logistics/Returns/Audit: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================
-- [FA] خلاصه نتیجه
-- [EN] Summary
-- ============================================================
PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - All OLTP indexes created. / تمام Index های OLTP ایجاد شدند.';
PRINT N'  Groups: Infrastructure, Customer, Catalog, Inventory,';
PRINT N'          Marketing, Sales, Payment, Logistics/Returns/Audit';
PRINT N'============================================================';
GO



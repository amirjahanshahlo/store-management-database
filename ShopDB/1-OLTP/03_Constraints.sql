/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 03_Constraints.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] افزودن تمام محدودیت‌های PK، UQ، CK و FK به ترتیب صحیح وابستگی.
       هر گروه در یک Transaction مستقل با TRY/CATCH اجرا می‌شود.
       نکته: GO عمداً داخل بلوک Transaction استفاده نشده، چون GO پایان
       یک Batch است و داخل Transaction مجاز نیست.
  [EN] Adds all PK, UQ, CK, and FK constraints in correct dependency order.
       Each group runs inside its own TRY/CATCH transaction.
       Note: GO is intentionally avoided inside transaction blocks since
       GO ends a batch and is not valid mid-transaction.
================================================================================
*/

USE ShopDB;
GO

/* ============================================================================
   گروه 1: Infrastructure — Addresses، Branches، Departments، Employees
   ⚠ ترتیب داخلی مهم است: Addresses → Branches → Departments → Employees
     (Employees به هر سه قبلی FK دارد)
============================================================================ */
BEGIN TRANSACTION T_Infra;
BEGIN TRY

    -- ──────────────────────────────────────────────────────────────────
    -- 01. Crm.Addresses
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Crm.Addresses ADD
        CONSTRAINT PK_Addresses
            PRIMARY KEY (AddressID),

        CONSTRAINT CK_Addresses_PostalCode
            CHECK (PostalCode IS NULL
                   OR (LEN(PostalCode) = 10
                       AND PostalCode NOT LIKE N'%[^0-9]%'));

    -- ──────────────────────────────────────────────────────────────────
    -- 02. Admin.Branches
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Admin.Branches ADD
        CONSTRAINT PK_Branches
            PRIMARY KEY (BranchID),

        CONSTRAINT UQ_Branches_Code
            UNIQUE (BranchCode),

        CONSTRAINT CK_Branches_Phone
            CHECK (PhoneNumber IS NULL
                   OR (LEN(PhoneNumber) BETWEEN 8 AND 20
                       AND PhoneNumber NOT LIKE N'%[^0-9]%')),

        CONSTRAINT FK_Branches_Address
            FOREIGN KEY (AddressID)
            REFERENCES Crm.Addresses (AddressID)
            ON DELETE SET NULL;

    -- ──────────────────────────────────────────────────────────────────
    -- 03. Hr.Departments
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Hr.Departments ADD
        CONSTRAINT PK_Departments
            PRIMARY KEY (DepartmentID),

        CONSTRAINT UQ_Departments_Name
            UNIQUE (DepartmentName),

        CONSTRAINT FK_Departments_Parent
            FOREIGN KEY (ParentDepartmentID)
            REFERENCES Hr.Departments (DepartmentID),

        CONSTRAINT FK_Departments_Branch
            FOREIGN KEY (BranchID)
            REFERENCES Admin.Branches (BranchID);

    -- ──────────────────────────────────────────────────────────────────
    -- 04. Hr.Employees
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Hr.Employees ADD
        CONSTRAINT PK_Employees
            PRIMARY KEY (EmployeeID),

        CONSTRAINT UQ_Employees_NationalCode
            UNIQUE (NationalCode),

        CONSTRAINT UQ_Employees_Email
            UNIQUE (Email),

        CONSTRAINT UQ_Employees_Phone
            UNIQUE (PhoneNumber),

        CONSTRAINT CK_Employees_Email
            CHECK (Email LIKE N'%@%' AND Email LIKE N'%.%'),

        CONSTRAINT CK_Employees_Phone
            CHECK (PhoneNumber NOT LIKE N'%[^0-9]%'
                   AND LEN(PhoneNumber) = 11
                   AND PhoneNumber LIKE N'09%'),

        CONSTRAINT CK_Employees_Salary
            CHECK (Salary > 0),

        CONSTRAINT CK_Employees_SalaryType
            CHECK (SalaryType IN (N'Monthly', N'Hourly')),

        CONSTRAINT CK_Employees_Dates
            CHECK (TerminationDate IS NULL OR TerminationDate >= HireDate),

        CONSTRAINT CK_Employees_SelfManager
            CHECK (ManagerID IS NULL OR ManagerID <> EmployeeID),

        CONSTRAINT FK_Employees_Department
            FOREIGN KEY (DepartmentID)
            REFERENCES Hr.Departments (DepartmentID),

        CONSTRAINT FK_Employees_Branch
            FOREIGN KEY (BranchID)
            REFERENCES Admin.Branches (BranchID),

        CONSTRAINT FK_Employees_Manager
            FOREIGN KEY (ManagerID)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Employees_Address
            FOREIGN KEY (AddressID)
            REFERENCES Crm.Addresses (AddressID)
            ON DELETE SET NULL,

        CONSTRAINT FK_Employees_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Employees_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Infra;
    PRINT N'[OK] Group 1 (Infrastructure) constraints applied. / گروه 1 (زیرساخت) اعمال شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Infra;
    PRINT N'[ERROR] Group 1 (Infrastructure): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 2: Customer & Loyalty
============================================================================ */
BEGIN TRANSACTION T_Customer;
BEGIN TRY

    -- ──────────────────────────────────────────────────────────────────
    -- 05. Crm.Customers
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Crm.Customers ADD
        CONSTRAINT PK_Customers
            PRIMARY KEY (CustomerID),

        CONSTRAINT UQ_Customers_Email
            UNIQUE (Email),

        CONSTRAINT UQ_Customers_Phone
            UNIQUE (PhoneNumber),

        CONSTRAINT CK_Customers_Email
            CHECK (Email LIKE N'%@%' AND Email LIKE N'%.%'),

        CONSTRAINT CK_Customers_Phone
            CHECK (PhoneNumber NOT LIKE N'%[^0-9]%'
                   AND LEN(PhoneNumber) = 11
                   AND PhoneNumber LIKE N'09%'),

        CONSTRAINT CK_Customers_LoyaltyPoints
            CHECK (LoyaltyPoints >= 0),

        CONSTRAINT CK_Customers_Tier
            CHECK (CustomerTier IN (N'Bronze', N'Silver', N'Gold', N'Platinum',N'ld')),

        CONSTRAINT CK_Customers_Type
            CHECK (CustomerType IN (N'Individual', N'Corporate')),

        CONSTRAINT FK_Customers_Address
            FOREIGN KEY (AddressID)
            REFERENCES Crm.Addresses (AddressID)
            ON DELETE SET NULL,

        CONSTRAINT FK_Customers_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Customers_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 06. Crm.CustomerActivity
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Crm.CustomerActivity ADD
        CONSTRAINT PK_CustomerActivity
            PRIMARY KEY (ActivityID),

        CONSTRAINT CK_CustomerActivity_Type
            CHECK (ActivityType IN (
                N'Login', N'Logout', N'Register',
                N'Purchase', N'Return', N'WishlistAdd',
                N'CartAdd', N'CartRemove', N'ReviewPost'
            )),

        CONSTRAINT FK_CustomerActivity_Customer
            FOREIGN KEY (CustomerID)
            REFERENCES Crm.Customers (CustomerID);

    COMMIT TRANSACTION T_Customer;
    PRINT N'[OK] Group 2 (Customer) constraints applied. / گروه 2 (مشتری) اعمال شد.';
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

    -- ──────────────────────────────────────────────────────────────────
    -- 07. Catalog.Categories
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Catalog.Categories ADD
        CONSTRAINT PK_Categories
            PRIMARY KEY (CategoryID),

        CONSTRAINT UQ_Categories_Name
            UNIQUE (CategoryName),

        CONSTRAINT UQ_Categories_Slug
            UNIQUE (Slug),

        CONSTRAINT FK_Categories_Parent
            FOREIGN KEY (ParentCategoryID)
            REFERENCES Catalog.Categories (CategoryID),

        CONSTRAINT FK_Categories_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Categories_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 08. Catalog.Suppliers
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Catalog.Suppliers ADD
        CONSTRAINT PK_Suppliers
            PRIMARY KEY (SupplierID),

        CONSTRAINT UQ_Suppliers_Company
            UNIQUE (CompanyName),

        CONSTRAINT CK_Suppliers_Phone
            CHECK (PhoneNumber NOT LIKE N'%[^0-9]%'
                   AND LEN(PhoneNumber) = 11
                   AND PhoneNumber LIKE N'09%'),

        CONSTRAINT CK_Suppliers_Email
            CHECK (Email LIKE N'%@%' AND Email LIKE N'%.%'),

        CONSTRAINT CK_Suppliers_Rating
            CHECK (Rating IS NULL OR Rating BETWEEN 1 AND 5),

        CONSTRAINT FK_Suppliers_Address
            FOREIGN KEY (AddressID)
            REFERENCES Crm.Addresses (AddressID)
            ON DELETE SET NULL,

        CONSTRAINT FK_Suppliers_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Suppliers_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 09. Catalog.Products
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Catalog.Products ADD
        CONSTRAINT PK_Products
            PRIMARY KEY (ProductID),

        CONSTRAINT UQ_Products_SKU
            UNIQUE (SKU),

        CONSTRAINT UQ_Products_Barcode
            UNIQUE (Barcode),

        CONSTRAINT CK_Products_Price
            CHECK (Price > 0),

        CONSTRAINT CK_Products_CostPrice
            CHECK (CostPrice > 0),

        CONSTRAINT CK_Products_Weight
            CHECK (Weight IS NULL OR Weight > 0),

        CONSTRAINT CK_Products_MinStock
            CHECK (MinStockLevel >= 0),

        CONSTRAINT FK_Products_Category
            FOREIGN KEY (CategoryID)
            REFERENCES Catalog.Categories (CategoryID),

        CONSTRAINT FK_Products_Supplier
            FOREIGN KEY (SupplierID)
            REFERENCES Catalog.Suppliers (SupplierID),

        CONSTRAINT FK_Products_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Products_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 10. Catalog.ProductPriceHistory
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Catalog.ProductPriceHistory ADD
        CONSTRAINT PK_ProductPriceHistory
            PRIMARY KEY (HistoryID),

        CONSTRAINT CK_PriceHistory_Prices
            CHECK (OldPrice > 0 AND NewPrice > 0),

        CONSTRAINT FK_PriceHistory_Product
            FOREIGN KEY (ProductID)
            REFERENCES Catalog.Products (ProductID),

        CONSTRAINT FK_PriceHistory_ChangedBy
            FOREIGN KEY (ChangedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Catalog;
    PRINT N'[OK] Group 3 (Catalog) constraints applied. / گروه 3 (کاتالوگ) اعمال شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Catalog;
    PRINT N'[ERROR] Group 3 (Catalog): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 4: Inventory
============================================================================ */
BEGIN TRANSACTION T_Inventory;
BEGIN TRY

    -- ──────────────────────────────────────────────────────────────────
    -- 11. Inventory.Inventory
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Inventory.Inventory ADD
        CONSTRAINT PK_Inventory
            PRIMARY KEY (InventoryID),

        CONSTRAINT UQ_Inventory_Branch_Product
            UNIQUE (BranchID, ProductID),

        CONSTRAINT CK_Inventory_OnHand
            CHECK (QuantityOnHand >= 0),

        CONSTRAINT CK_Inventory_Reserved
            CHECK (QuantityReserved >= 0),

        CONSTRAINT CK_Inventory_Reorder
            CHECK (ReorderLevel >= 0),

        CONSTRAINT FK_Inventory_Branch
            FOREIGN KEY (BranchID)
            REFERENCES Admin.Branches (BranchID),

        CONSTRAINT FK_Inventory_Product
            FOREIGN KEY (ProductID)
            REFERENCES Catalog.Products (ProductID);

    -- ──────────────────────────────────────────────────────────────────
    -- 12. Inventory.InventoryTransactions
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Inventory.InventoryTransactions ADD
        CONSTRAINT PK_InventoryTransactions
            PRIMARY KEY (TransactionID),

        CONSTRAINT CK_InventoryTransactions_Type
            CHECK (TransactionType IN (
                N'Sale', N'Purchase', N'Return', N'Adjustment', N'Transfer'
            )),

        CONSTRAINT FK_InvTx_Inventory
            FOREIGN KEY (InventoryID)
            REFERENCES Inventory.Inventory (InventoryID),

        CONSTRAINT FK_InvTx_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Inventory;
    PRINT N'[OK] Group 4 (Inventory) constraints applied. / گروه 4 (انبار) اعمال شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Inventory;
    PRINT N'[ERROR] Group 4 (Inventory): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 5: Marketing / Promotions
============================================================================ */
BEGIN TRANSACTION T_Marketing;
BEGIN TRY

    -- ──────────────────────────────────────────────────────────────────
    -- 13. Marketing.Coupons
    -- اصلاح: PK_Coupons که کامنت شده بود بازگردانده شد
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Marketing.Coupons ADD
        CONSTRAINT PK_Coupons
            PRIMARY KEY (CouponID),

        CONSTRAINT UQ_Coupons_Code
            UNIQUE (Code),

        CONSTRAINT CK_Coupons_DiscountType
            CHECK (DiscountType IN (N'Percent', N'Fixed')),

        CONSTRAINT CK_Coupons_DiscountValue
            CHECK (DiscountValue > 0),

        CONSTRAINT CK_Coupons_PercentRange
            CHECK (DiscountType <> N'Percent' OR DiscountValue <= 100),

        CONSTRAINT CK_Coupons_Dates
            CHECK (EndDate > StartDate),

        CONSTRAINT CK_Coupons_UsageCount
            CHECK (UsageCount >= 0),

        CONSTRAINT FK_Coupons_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 14. Marketing.CouponUsage
    -- اصلاح: PK_CouponUsage که کامنت شده بود بازگردانده شد
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Marketing.CouponUsage ADD
        CONSTRAINT PK_CouponUsage
            PRIMARY KEY (UsageID),

        CONSTRAINT FK_CouponUsage_Coupon
            FOREIGN KEY (CouponID)
            REFERENCES Marketing.Coupons (CouponID),

        CONSTRAINT FK_CouponUsage_Customer
            FOREIGN KEY (CustomerID)
            REFERENCES Crm.Customers (CustomerID);

    COMMIT TRANSACTION T_Marketing;
    PRINT N'[OK] Group 5 (Marketing) constraints applied. / گروه 5 (بازاریابی) اعمال شد.';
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

    -- ──────────────────────────────────────────────────────────────────
    -- 15. Sales.Orders
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Sales.Orders ADD
        CONSTRAINT PK_Orders
            PRIMARY KEY (OrderID),

        CONSTRAINT CK_Orders_Status
            CHECK (OrderStatus IN (
                N'در انتظار پرداخت', N'پرداخت شده',
                N'در حال آماده‌سازی', N'ارسال شده',
                N'تحویل شده', N'لغو شده', N'مرجوع شده'
            )),

        CONSTRAINT CK_Orders_Source
            CHECK (OrderSource IN (N'InStore', N'Online', N'Phone', N'App')),

        CONSTRAINT CK_Orders_Amounts
            CHECK (SubTotalAmount >= 0
                   AND DiscountAmount >= 0
                   AND TaxAmount     >= 0
                   AND ShippingCost  >= 0
                   AND FinalAmount   >= 0),

        CONSTRAINT FK_Orders_Customer
            FOREIGN KEY (CustomerID)
            REFERENCES Crm.Customers (CustomerID),

        CONSTRAINT FK_Orders_Employee
            FOREIGN KEY (EmployeeID)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Orders_Branch
            FOREIGN KEY (BranchID)
            REFERENCES Admin.Branches (BranchID),

        CONSTRAINT FK_Orders_ShippingAddr
            FOREIGN KEY (ShippingAddressID)
            REFERENCES Crm.Addresses (AddressID),

        CONSTRAINT FK_Orders_BillingAddr
            FOREIGN KEY (BillingAddressID)
            REFERENCES Crm.Addresses (AddressID),

        CONSTRAINT FK_Orders_Coupon
            FOREIGN KEY (CouponID)
            REFERENCES Marketing.Coupons (CouponID),

        CONSTRAINT FK_Orders_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Orders_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 16. Sales.OrderStatusHistory
    -- اصلاح: نام جدول از OrderstatusHistory به OrderStatusHistory تصحیح شد
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Sales.OrderStatusHistory ADD
        CONSTRAINT PK_OrderStatusHistory
            PRIMARY KEY (HistoryID),

        CONSTRAINT FK_OSH_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID),

        CONSTRAINT FK_OSH_ChangedBy
            FOREIGN KEY (ChangedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 17. Sales.OrderItems
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Sales.OrderItems ADD
        CONSTRAINT PK_OrderItems
            PRIMARY KEY (OrderItemID),

        CONSTRAINT UQ_OrderItems_Order_Product
            UNIQUE (OrderID, ProductID),

        CONSTRAINT CK_OI_Qty
            CHECK (Qty > 0),

        CONSTRAINT CK_OI_UnitPrice
            CHECK (UnitPrice >= 0),

        CONSTRAINT CK_OI_CostPrice
            CHECK (CostPrice >= 0),

        CONSTRAINT CK_OI_Discount
            CHECK (Discount >= 0),

        CONSTRAINT FK_OI_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID),

        CONSTRAINT FK_OI_Product
            FOREIGN KEY (ProductID)
            REFERENCES Catalog.Products (ProductID),

        CONSTRAINT FK_OI_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_OI_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Sales;
    PRINT N'[OK] Group 6 (Sales) constraints applied. / گروه 6 (فروش) اعمال شد.';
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

    -- ──────────────────────────────────────────────────────────────────
    -- 18. Payment.Payments
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Payment.Payments ADD
        CONSTRAINT PK_Payments
            PRIMARY KEY (PaymentID),

        CONSTRAINT CK_Payments_Method
            CHECK (PaymentMethod IN (
                N'نقدی', N'کارت‌خوان', N'درگاه اینترنتی',
                N'پرداخت در محل', N'کیف پول', N'انتقال بانکی'
            )),

        CONSTRAINT CK_Payments_Amount
            CHECK (Amount > 0),

        CONSTRAINT FK_Payments_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID),

        CONSTRAINT FK_Payments_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Payments_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 19. Payment.PaymentStatusHistory
    -- اصلاح: نام جدول از PaymentstatusHistory به PaymentStatusHistory تصحیح شد
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Payment.PaymentStatusHistory ADD
        CONSTRAINT PK_PaymentStatusHistory
            PRIMARY KEY (HistoryID),

        CONSTRAINT CK_PSH_NewStatus
            CHECK (NewStatus IN (
                N'Pending', N'Processing', N'Settled',
                N'Failed', N'Refunded', N'Cancelled'
            )),

        CONSTRAINT FK_PSH_Payment
            FOREIGN KEY (PaymentID)
            REFERENCES Payment.Payments (PaymentID),

        CONSTRAINT FK_PSH_ChangedBy
            FOREIGN KEY (ChangedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Payment;
    PRINT N'[OK] Group 7 (Payment) constraints applied. / گروه 7 (پرداخت) اعمال شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Payment;
    PRINT N'[ERROR] Group 7 (Payment): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 8: Logistics، Returns و Audit
============================================================================ */
BEGIN TRANSACTION T_Logistics;
BEGIN TRY

    -- ──────────────────────────────────────────────────────────────────
    -- 20. Shipping.Shipments
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Shipping.Shipments ADD
        CONSTRAINT PK_Shipments
            PRIMARY KEY (ShipmentID),

        CONSTRAINT CK_Shipments_Status
            CHECK (ShippingStatus IN (
                N'در حال ارسال', N'تحویل داده شد', N'لغو شد', N'مرجوع شد'
            )),

        CONSTRAINT CK_Shipments_Dates
            CHECK (EstDeliveryDate IS NULL OR EstDeliveryDate >= ShippedDate),

        CONSTRAINT FK_Shipments_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID),

        CONSTRAINT FK_Shipments_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Shipments_UpdatedBy
            FOREIGN KEY (UpdatedBy)
            REFERENCES Hr.Employees (EmployeeID);

    -- ──────────────────────────────────────────────────────────────────
    -- 21. Returns.Returns
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Returns.Returns ADD
        CONSTRAINT PK_Returns
            PRIMARY KEY (ReturnID),

        CONSTRAINT CK_Returns_Status
            CHECK (Status IN (
                N'در انتظار بررسی', N'تایید شده', N'رد شده', N'تکمیل شده'
            )),

        CONSTRAINT FK_Returns_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID),

        CONSTRAINT FK_Returns_Customer
            FOREIGN KEY (CustomerID)
            REFERENCES Crm.Customers (CustomerID),

        CONSTRAINT FK_Returns_ApprovedBy
            FOREIGN KEY (ApprovedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Returns_CreatedBy
            FOREIGN KEY (CreatedBy)
            REFERENCES Hr.Employees (EmployeeID),

        CONSTRAINT FK_Returns_Branch
            FOREIGN KEY (BranchID)
            REFERENCES Admin.Branches (BranchID);

    -- ──────────────────────────────────────────────────────────────────
    -- 22. Returns.ReturnItems
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Returns.ReturnItems ADD
        CONSTRAINT PK_ReturnItems
            PRIMARY KEY (ReturnItemID),

        CONSTRAINT CK_RI_Qty
            CHECK (Qty > 0),

        CONSTRAINT CK_RI_Condition
            CHECK (Condition IS NULL
                   OR Condition IN (N'سالم', N'معیوب', N'باز شده')),

        CONSTRAINT FK_RI_Return
            FOREIGN KEY (ReturnID)
            REFERENCES Returns.Returns (ReturnID),

        CONSTRAINT FK_RI_Product
            FOREIGN KEY (ProductID)
            REFERENCES Catalog.Products (ProductID);

    -- ──────────────────────────────────────────────────────────────────
    -- 23. Admin.AuditLog
    -- ──────────────────────────────────────────────────────────────────
    ALTER TABLE Admin.AuditLog ADD
        CONSTRAINT PK_AuditLog
            PRIMARY KEY (LogID),

        CONSTRAINT CK_Audit_ActionType
            CHECK (ActionType IN (N'INSERT', N'UPDATE', N'DELETE')),

        CONSTRAINT FK_Audit_ChangedBy
            FOREIGN KEY (ChangedBy)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_Logistics;
    PRINT N'[OK] Group 8 (Logistics/Returns/Audit) constraints applied. / گروه 8 (ارسال/مرجوعی/حسابرسی) اعمال شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Logistics;
    PRINT N'[ERROR] Group 8 (Logistics/Returns/Audit): ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

/* ============================================================================
   گروه 9: Deferred FKs
   این FK ها به دلیل Circular Dependency در پایان اضافه می‌شوند:
     - Admin.Branches.ManagerID         → Hr.Employees
     - Hr.Departments.ManagerEmployeeID → Hr.Employees
     - Marketing.CouponUsage.OrderID    → Sales.Orders
   اصلاح: GO از داخل Transaction ها حذف شد
============================================================================ */
BEGIN TRANSACTION T_DeferredFK1;
BEGIN TRY

    ALTER TABLE Admin.Branches
        ADD CONSTRAINT FK_Branches_Manager
            FOREIGN KEY (ManagerID)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_DeferredFK1;
    PRINT N'[OK] FK_Branches_Manager applied.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_DeferredFK1;
    PRINT N'[ERROR] FK_Branches_Manager: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

BEGIN TRANSACTION T_DeferredFK2;
BEGIN TRY

    ALTER TABLE Hr.Departments
        ADD CONSTRAINT FK_Departments_Manager
            FOREIGN KEY (ManagerEmployeeID)
            REFERENCES Hr.Employees (EmployeeID);

    COMMIT TRANSACTION T_DeferredFK2;
    PRINT N'[OK] FK_Departments_Manager applied.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_DeferredFK2;
    PRINT N'[ERROR] FK_Departments_Manager: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

BEGIN TRANSACTION T_DeferredFK3;
BEGIN TRY

    ALTER TABLE Marketing.CouponUsage
        ADD CONSTRAINT FK_CouponUsage_Order
            FOREIGN KEY (OrderID)
            REFERENCES Sales.Orders (OrderID);

    COMMIT TRANSACTION T_DeferredFK3;
    PRINT N'[OK] FK_CouponUsage_Order applied.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_DeferredFK3;
    PRINT N'[ERROR] FK_CouponUsage_Order: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

PRINT N'';
PRINT N'================================================';
PRINT N'[OK] ShopDB v5.0 - All constraints applied successfully. / تمام Constraint ها اعمال شدند.';
PRINT N'================================================';
GO

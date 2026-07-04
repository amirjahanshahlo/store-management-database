/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 09_Triggers.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Trigger های OLTP برای خودکارسازی و یکپارچگی داده.
       نکات مهم:
         - هر Trigger با SET NOCOUNT ON شروع می‌شود
         - Trigger ها Multi-Row را پشتیبانی می‌کنند (FROM inserted)
         - از RAISERROR + ROLLBACK برای خطاهای منطقی استفاده شده
  [EN] OLTP Triggers for automation and data integrity.
       Key notes:
         - Each trigger starts with SET NOCOUNT ON
         - All triggers support multi-row operations (FROM inserted)
         - RAISERROR + ROLLBACK used for business rule violations
--------------------------------------------------------------------------------
  Triggers:
    trg_Customers_Audit              - Audit روی تغییرات مشتری
    trg_Orders_StatusHistory         - تاریخچه خودکار وضعیت سفارش
    trg_OrderItems_UpdateInventory   - کسر موجودی بعد از ثبت آیتم
    trg_OrderItems_InventoryTxn      - ثبت تراکنش انبار خودکار
    trg_CouponUsage_Audit            - Audit استفاده از کوپن
    trg_Inventory_NoNegativeStock    - جلوگیری از موجودی منفی
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- TRIGGER 1: trg_Customers_Audit
-- [FA] ثبت خودکار تغییرات اطلاعات مشتری در جدول Audit
--      اجرا می‌شود: بعد از UPDATE روی Crm.Customers
-- [EN] Auto-log customer data changes into the AuditLog table.
--      Fires: AFTER UPDATE on Crm.Customers
-- ============================================================
CREATE OR ALTER TRIGGER trg_Customers_Audit
ON Crm.Customers
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Admin.AuditLog
    (
        TableName,
        RecordID,
        ActionType,
        ChangedBy,
        ChangedAt
    )
    SELECT
        'Crm.Customers',
        i.CustomerID,
        'UPDATE',
        SYSTEM_USER,        -- [FA] کاربر SQL در حال اجرا | [EN] Current SQL login
        GETDATE()
    FROM inserted i;

END;
GO


-- ============================================================
-- TRIGGER 2: trg_Orders_StatusHistory
-- [FA] ثبت خودکار تاریخچه وضعیت سفارش هنگام تغییر OrderStatus
--      اجرا می‌شود: بعد از UPDATE روی Sales.Orders
--      نکته: OldStatus از جدول deleted خوانده می‌شود
-- [EN] Auto-log order status changes into OrderStatusHistory.
--      Fires: AFTER UPDATE on Sales.Orders
--      Note: OldStatus is read from the deleted pseudo-table
-- ============================================================
CREATE OR ALTER TRIGGER trg_Orders_StatusHistory
ON Sales.Orders
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    -- [FA] فقط اگر ستون OrderStatus تغییر کرده باشد
    -- [EN] Only fire if the OrderStatus column was actually changed
    IF UPDATE(OrderStatus)
    BEGIN
        INSERT INTO Sales.OrderStatusHistory
        (
            OrderID,
            OldStatus,
            NewStatus,
            ChangedAt,
            ChangedBy
        )
        SELECT
            i.OrderID,
            d.OrderStatus,  -- [FA] وضعیت قبل از تغییر | [EN] Previous status
            i.OrderStatus,  -- [FA] وضعیت جدید          | [EN] New status
            GETDATE(),
            SYSTEM_USER
        FROM inserted i
        INNER JOIN deleted d ON i.OrderID = d.OrderID;
    END

END;
GO


-- ============================================================
-- TRIGGER 3: trg_OrderItems_UpdateInventory
-- [FA] کسر خودکار موجودی انبار بعد از ثبت آیتم سفارش
--      اجرا می‌شود: بعد از INSERT روی Sales.OrderItems
--      مهم: کسر روی اولین شعبه‌ای که موجودی کافی دارد اعمال می‌شود
-- [EN] Auto-deduct inventory when an order item is inserted.
--      Fires: AFTER INSERT on Sales.OrderItems
-- ============================================================
CREATE OR ALTER TRIGGER trg_OrderItems_UpdateInventory
ON Sales.OrderItems
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- [FA] کسر موجودی از Inventory (بدون محدودیت شعبه - ساده‌سازی)
    -- [EN] Deduct from Inventory (branch-agnostic - simplified approach)
    UPDATE inv
    SET    inv.QuantityOnHand = inv.QuantityOnHand - i.Qty
    FROM   Inventory.Inventory inv
    INNER JOIN inserted i ON inv.ProductID = i.ProductID;

END;
GO


-- ============================================================
-- TRIGGER 4: trg_OrderItems_InventoryTxn
-- [FA] ثبت خودکار تراکنش انبار برای هر آیتم فروخته‌شده
--      اجرا می‌شود: بعد از INSERT روی Sales.OrderItems
-- [EN] Auto-record an inventory transaction for each sold item.
--      Fires: AFTER INSERT on Sales.OrderItems
-- ============================================================
CREATE OR ALTER TRIGGER trg_OrderItems_InventoryTxn
ON Sales.OrderItems
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    -- [FA] یافتن InventoryID متناظر برای هر آیتم و ثبت تراکنش
    -- [EN] Find matching InventoryID per item and record transaction
    INSERT INTO Inventory.InventoryTransactions
    (
        InventoryID,
        QuantityChange,
        TransactionType,
        CreatedAt
    )
    SELECT
        inv.InventoryID,
        -i.Qty,             -- [FA] منفی = خروج از انبار | [EN] Negative = stock out
        'SALE',
        GETDATE()
    FROM inserted i
    INNER JOIN Inventory.Inventory inv ON inv.ProductID = i.ProductID;

END;
GO


-- ============================================================
-- TRIGGER 5: trg_CouponUsage_Audit
-- [FA] Audit خودکار برای هر استفاده از کوپن
--      اجرا می‌شود: بعد از INSERT روی Marketing.CouponUsage
-- [EN] Auto-audit every coupon usage.
--      Fires: AFTER INSERT on Marketing.CouponUsage
-- ============================================================
CREATE OR ALTER TRIGGER trg_CouponUsage_Audit
ON Marketing.CouponUsage
AFTER INSERT
AS
BEGIN
    SET NOCOUNT ON;

    INSERT INTO Admin.AuditLog
    (
        TableName,
        RecordID,
        ActionType,
        ChangedBy,
        ChangedAt
    )
    SELECT
        'Marketing.CouponUsage',
        i.UsageID,
        'INSERT',
        SYSTEM_USER,
        GETDATE()
    FROM inserted i;

END;
GO


-- ============================================================
-- TRIGGER 6: trg_Inventory_NoNegativeStock
-- [FA] جلوگیری از منفی شدن موجودی انبار
--      این Trigger یک قانون تجاری مهم را اجرا می‌کند:
--      موجودی هیچ محصولی نباید کمتر از صفر شود.
--      اجرا می‌شود: بعد از UPDATE روی Inventory.Inventory
-- [EN] Prevent inventory from going negative.
--      Enforces a critical business rule:
--      No product's stock can fall below zero.
--      Fires: AFTER UPDATE on Inventory.Inventory
-- ============================================================
CREATE OR ALTER TRIGGER trg_Inventory_NoNegativeStock
ON Inventory.Inventory
AFTER UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS
    (
        SELECT 1
        FROM inserted
        WHERE QuantityOnHand < 0
    )
    BEGIN
        RAISERROR(
            N'[BUSINESS RULE VIOLATION] Inventory cannot go negative. Transaction rolled back.',
            16,
            1
        );
        ROLLBACK TRANSACTION;
    END

END;
GO

-- ============================================================
-- [FA] خلاصه
-- [EN] Summary
-- ============================================================
PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - All triggers created. / تمام Trigger ها ایجاد شدند.';
PRINT N'  trg_Customers_Audit';
PRINT N'  trg_Orders_StatusHistory';
PRINT N'  trg_OrderItems_UpdateInventory';
PRINT N'  trg_OrderItems_InventoryTxn';
PRINT N'  trg_CouponUsage_Audit';
PRINT N'  trg_Inventory_NoNegativeStock';
PRINT N'============================================================';
GO

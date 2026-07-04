/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 08_Procedures.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Stored Procedure های اصلی برای عملیات OLTP.
       هر Procedure با TRY/CATCH و SET NOCOUNT ON نوشته شده است.
  [EN] Core stored procedures for OLTP operations.
       Each procedure uses TRY/CATCH and SET NOCOUNT ON.
--------------------------------------------------------------------------------
  Procedures:
    Sales.usp_CreateOrder               - ثبت سفارش جدید
    Sales.usp_UpdateOrderStatus         - تغییر وضعیت سفارش
    Payment.usp_CreatePayment           - ثبت پرداخت
    Inventory.usp_AddInventoryTxn       - ثبت تراکنش انبار
    Returns.usp_CreateReturn            - ثبت مرجوعی
    Analytics.usp_GetSalesByDateRange   - گزارش فروش بازه زمانی
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- PROC 1: Sales.usp_CreateOrder
-- [FA] ثبت سفارش جدید برای یک مشتری
--      پارامتر خروجی: @NewOrderID برای استفاده در لایه اپلیکیشن
-- [EN] Create a new order for a customer.
--      Output parameter: @NewOrderID for use in the application layer.
-- ============================================================
CREATE OR ALTER PROCEDURE Sales.usp_CreateOrder
(
    @CustomerID     INT,
    @BranchID       INT             = NULL,
    @OrderSource    VARCHAR(50)     = 'Online',
    @NewOrderID     INT             OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        INSERT INTO Sales.Orders
        (
            CustomerID,
            BranchID,
            OrderDate,
            OrderStatus,
            OrderSource
        )
        VALUES
        (
            @CustomerID,
            @BranchID,
            GETDATE(),
            'Pending',
            @OrderSource
        );

        -- [FA] برگرداندن ID سفارش جدید
        -- [EN] Return the new order's ID
        SET @NewOrderID = SCOPE_IDENTITY();

        PRINT N'[OK] Order created. OrderID = ' + CAST(@NewOrderID AS VARCHAR);

    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_CreateOrder: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO


-- ============================================================
-- PROC 2: Sales.usp_UpdateOrderStatus
-- [FA] تغییر وضعیت سفارش و ثبت تاریخچه
--      هر تغییر وضعیت در OrderStatusHistory هم ثبت می‌شود
-- [EN] Update order status and log the change in history table.
-- ============================================================
CREATE OR ALTER PROCEDURE Sales.usp_UpdateOrderStatus
(
    @OrderID        INT,
    @NewStatus      NVARCHAR(50),
    @ChangedBy      NVARCHAR(100)   = 'System'
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        -- [FA] ابتدا وضعیت قبلی را دریافت کن
        -- [EN] Fetch the previous status first
        DECLARE @OldStatus NVARCHAR(50);
        SELECT @OldStatus = OrderStatus
        FROM Sales.Orders
        WHERE OrderID = @OrderID;

        IF @OldStatus IS NULL
        BEGIN
            RAISERROR(N'[ERROR] OrderID %d not found.', 16, 1, @OrderID);
            RETURN;
        END

        -- [FA] بروزرسانی وضعیت سفارش
        -- [EN] Update order status
        UPDATE Sales.Orders
        SET OrderStatus = @NewStatus
        WHERE OrderID = @OrderID;

        -- [FA] ثبت در تاریخچه وضعیت
        -- [EN] Log in status history
        INSERT INTO Sales.OrderStatusHistory
        (
            OrderID,
            OldStatus,
            NewStatus,
            ChangedAt,
            ChangedBy
        )
        VALUES
        (
            @OrderID,
            @OldStatus,
            @NewStatus,
            GETDATE(),
            @ChangedBy
        );

        PRINT N'[OK] OrderID ' + CAST(@OrderID AS VARCHAR)
            + N' status changed: ' + @OldStatus + N' → ' + @NewStatus;

    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_UpdateOrderStatus: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO


-- ============================================================
-- PROC 3: Payment.usp_CreatePayment
-- [FA] ثبت پرداخت برای یک سفارش
-- [EN] Record a payment for an order.
-- ============================================================
CREATE OR ALTER PROCEDURE Payment.usp_CreatePayment
(
    @OrderID        INT,
    @Amount         DECIMAL(18, 2),
    @PaymentMethod  NVARCHAR(50),
    @NewPaymentID   INT             OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        INSERT INTO Payment.Payments
        (
            OrderID,
            Amount,
            PaymentMethod,
            PaymentDate
        )
        VALUES
        (
            @OrderID,
            @Amount,
            @PaymentMethod,
            GETDATE()
        );

        SET @NewPaymentID = SCOPE_IDENTITY();

        PRINT N'[OK] Payment created. PaymentID = ' + CAST(@NewPaymentID AS VARCHAR);

    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_CreatePayment: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO


-- ============================================================
-- PROC 4: Inventory.usp_AddInventoryTxn
-- [FA] ثبت تراکنش موجودی انبار (ورود / خروج / تعدیل)
-- [EN] Record an inventory transaction (inbound / outbound / adjustment).
-- ============================================================
CREATE OR ALTER PROCEDURE Inventory.usp_AddInventoryTxn
(
    @InventoryID        INT,
    @QuantityChange     INT,                -- [FA] مثبت = ورود | منفی = خروج
    @TransactionType    NVARCHAR(50)        -- SALE / RETURN / RESTOCK / ADJUSTMENT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        INSERT INTO Inventory.InventoryTransactions
        (
            InventoryID,
            QuantityChange,
            TransactionType,
            CreatedAt
        )
        VALUES
        (
            @InventoryID,
            @QuantityChange,
            @TransactionType,
            GETDATE()
        );

        PRINT N'[OK] Inventory transaction recorded. Type = ' + @TransactionType;

    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_AddInventoryTxn: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO


-- ============================================================
-- PROC 5: Returns.usp_CreateReturn
-- [FA] ثبت درخواست مرجوعی توسط مشتری
-- [EN] Register a return request by a customer.
-- ============================================================
CREATE OR ALTER PROCEDURE Returns.usp_CreateReturn
(
    @OrderID        INT,
    @CustomerID     INT,
    @Reason         NVARCHAR(500),
    @NewReturnID    INT             OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY

        INSERT INTO Returns.Returns
        (
            OrderID,
            CustomerID,
            ReturnDate,
            Reason
        )
        VALUES
        (
            @OrderID,
            @CustomerID,
            GETDATE(),
            @Reason
        );

        SET @NewReturnID = SCOPE_IDENTITY();

        PRINT N'[OK] Return registered. ReturnID = ' + CAST(@NewReturnID AS VARCHAR);

    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_CreateReturn: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO


-- ============================================================
-- PROC 6: Analytics.usp_GetSalesByDateRange
-- [FA] گزارش فروش در یک بازه زمانی مشخص
--      با تجمیع درآمد، تعداد سفارش، و تعداد آیتم
-- [EN] Sales report for a given date range.
--      Aggregates revenue, order count, and items sold.
-- ============================================================
CREATE OR ALTER PROCEDURE Analytics.usp_GetSalesByDateRange
(
    @StartDate  DATE,
    @EndDate    DATE
)
AS
BEGIN
    SET NOCOUNT ON;

    -- [FA] اعتبارسنجی ورودی‌ها
    -- [EN] Input validation
    IF @StartDate > @EndDate
    BEGIN
        RAISERROR(N'[ERROR] StartDate cannot be after EndDate.', 16, 1);
        RETURN;
    END

    SELECT
        COUNT(DISTINCT o.OrderID)           AS TotalOrders,
        COUNT(DISTINCT o.CustomerID)        AS UniqueCustomers,
        SUM(oi.Qty)                         AS TotalItemsSold,
        SUM(oi.Qty * oi.UnitPrice)          AS GrossRevenue,
        SUM(o.DiscountAmount)               AS TotalDiscount,
        SUM(o.FinalAmount)                  AS NetRevenue
    FROM Sales.Orders o
    INNER JOIN Sales.OrderItems oi
        ON o.OrderID = oi.OrderID
    WHERE CAST(o.OrderDate AS DATE) BETWEEN @StartDate AND @EndDate;

END;
GO

-- ============================================================
-- [FA] خلاصه
-- [EN] Summary
-- ============================================================
PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - All stored procedures created. / تمام Procedure ها ایجاد شدند.';
PRINT N'  Sales.usp_CreateOrder';
PRINT N'  Sales.usp_UpdateOrderStatus';
PRINT N'  Payment.usp_CreatePayment';
PRINT N'  Inventory.usp_AddInventoryTxn';
PRINT N'  Returns.usp_CreateReturn';
PRINT N'  Analytics.usp_GetSalesByDateRange';
PRINT N'============================================================';
GO

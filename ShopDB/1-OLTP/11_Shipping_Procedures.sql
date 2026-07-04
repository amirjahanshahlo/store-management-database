/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 11_Shipping_Procedures.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Stored Procedure های مدیریت ارسال سفارش (Shipping.Shipments).
       نکته مهم: ستون‌های این جدول طبق 02_Tables.sql عبارتند از
       TrackingCode، ShippingMethod، ShippingStatus (نه نام‌های دیگر).
  [EN] Stored procedures for managing order shipments (Shipping.Shipments).
       Important: this table's actual columns (per 02_Tables.sql) are
       TrackingCode, ShippingMethod, ShippingStatus.
--------------------------------------------------------------------------------
  [FA] Procedure ها:
  [EN] Procedures:
    Shipping.usp_CreateShipment          - [FA] ثبت ارسال جدید برای یک سفارش
    Shipping.usp_UpdateShipmentStatus    - [FA] تغییر وضعیت ارسال
    Shipping.usp_MarkAsDelivered         - [FA] ثبت تحویل نهایی کالا
    Shipping.usp_GetShipmentTracking     - [FA] پیگیری ارسال با کد رهگیری
    Shipping.usp_GetPendingShipments     - [FA] گزارش ارسال‌های در انتظار
    Shipping.usp_ShipmentSummary         - [FA] خلاصه آماری وضعیت‌های ارسال
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- PROC 1: Shipping.usp_CreateShipment
-- [FA] ثبت ارسال جدید برای یک سفارش
-- [EN] Register a new shipment for an order
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_CreateShipment
(
    @OrderID            INT,
    @ShippedDate        DATE,
    @EstDeliveryDate    DATE            = NULL,
    @TrackingCode       NVARCHAR(255)   = NULL,
    @ShippingMethod     NVARCHAR(100)   = NULL,
    @ShippingCost       DECIMAL(18, 2)  = NULL,
    @NewShipmentID      INT             OUTPUT
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        INSERT INTO Shipping.Shipments
        (
            OrderID,
            ShippedDate,
            EstDeliveryDate,
            TrackingCode,
            ShippingMethod,
            ShippingCost,
            ShippingStatus
        )
        VALUES
        (
            @OrderID,
            @ShippedDate,
            @EstDeliveryDate,
            @TrackingCode,
            @ShippingMethod,
            @ShippingCost,
            N'در حال ارسال'
        );

        SET @NewShipmentID = SCOPE_IDENTITY();
        PRINT N'[OK] Shipment created. ShipmentID = ' + CAST(@NewShipmentID AS VARCHAR);
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_CreateShipment: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC 2: Shipping.usp_UpdateShipmentStatus
-- [FA] تغییر وضعیت یک ارسال (مثلاً از "در حال ارسال" به "تحویل شده")
-- [EN] Update the status of a shipment
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_UpdateShipmentStatus
(
    @ShipmentID     INT,
    @NewStatus      NVARCHAR(30)
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        UPDATE Shipping.Shipments
        SET ShippingStatus = @NewStatus,
            UpdatedAt      = SYSDATETIME()
        WHERE ShipmentID = @ShipmentID;

        IF @@ROWCOUNT = 0
            RAISERROR(N'[ERROR] ShipmentID %d not found.', 16, 1, @ShipmentID);

        PRINT N'[OK] ShipmentID ' + CAST(@ShipmentID AS VARCHAR) + N' status -> ' + @NewStatus;
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_UpdateShipmentStatus: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC 3: Shipping.usp_MarkAsDelivered
-- [FA] ثبت تاریخ تحویل نهایی و تغییر وضعیت به "تحویل شده"
-- [EN] Record final delivery date and set status to "Delivered"
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_MarkAsDelivered
(
    @ShipmentID     INT,
    @DeliveryDate   DATE
)
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        UPDATE Shipping.Shipments
        SET DeliveryDate   = @DeliveryDate,
            ShippingStatus = N'تحویل شده',
            UpdatedAt      = SYSDATETIME()
        WHERE ShipmentID = @ShipmentID;

        IF @@ROWCOUNT = 0
            RAISERROR(N'[ERROR] ShipmentID %d not found.', 16, 1, @ShipmentID);

        PRINT N'[OK] ShipmentID ' + CAST(@ShipmentID AS VARCHAR) + N' marked as delivered.';
    END TRY
    BEGIN CATCH
        PRINT N'[ERROR] usp_MarkAsDelivered: ' + ERROR_MESSAGE();
        THROW;
    END CATCH
END;
GO

-- ============================================================
-- PROC 4: Shipping.usp_GetShipmentTracking
-- [FA] پیگیری وضعیت یک ارسال با کد رهگیری
-- [EN] Track a shipment by its tracking code
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_GetShipmentTracking
(
    @TrackingCode NVARCHAR(255)
)
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ShipmentID,
        OrderID,
        TrackingCode,
        ShippingMethod,
        ShippedDate,
        EstDeliveryDate,
        DeliveryDate,
        ShippingStatus
    FROM Shipping.Shipments
    WHERE TrackingCode = @TrackingCode;
END;
GO

-- ============================================================
-- PROC 5: Shipping.usp_GetPendingShipments
-- [FA] فهرست ارسال‌هایی که هنوز تحویل داده نشده‌اند
-- [EN] List shipments that have not yet been delivered
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_GetPendingShipments
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ShipmentID,
        OrderID,
        TrackingCode,
        ShippingMethod,
        ShippedDate,
        EstDeliveryDate,
        ShippingStatus
    FROM Shipping.Shipments
    WHERE ShippingStatus IN (N'در حال ارسال', N'مرسوله ثبت شده')
    ORDER BY ShippedDate ASC;
END;
GO

-- ============================================================
-- PROC 6: Shipping.usp_ShipmentSummary
-- [FA] خلاصه آماری تعداد ارسال‌ها به تفکیک وضعیت
-- [EN] Aggregate count of shipments grouped by status
-- ============================================================
CREATE OR ALTER PROCEDURE Shipping.usp_ShipmentSummary
AS
BEGIN
    SET NOCOUNT ON;

    SELECT
        ShippingStatus,
        COUNT(*)                                      AS ShipmentCount,
        AVG(DATEDIFF(DAY, ShippedDate, DeliveryDate))  AS AvgDeliveryDays
    FROM Shipping.Shipments
    GROUP BY ShippingStatus;
END;
GO

PRINT N'[SUCCESS] ShopDB v5.0 - Shipping procedures created. / Procedure های ارسال ایجاد شدند.';
GO

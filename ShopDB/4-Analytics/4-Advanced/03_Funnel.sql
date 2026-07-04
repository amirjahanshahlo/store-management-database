/*
================================================================================
  ShopDW | Analytics - Order Status Funnel | SQL Server 2019+
  File    : 03_Funnel.sql
  Layer   : 4-Analytics / 4-Advanced
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] قیف وضعیت سفارش: چه تعداد سفارش از مرحله ثبت تا تحویل نهایی
       پیش می‌روند و در کجا بیشترین افت اتفاق می‌افتد.
       منبع: ShopDB.Sales.Orders (وضعیت زنده سفارش، نه FactSales).
  [EN] Order status funnel: how many orders progress from creation to
       final delivery, and where the biggest drop-off occurs.
       Source: ShopDB.Sales.Orders (live order status, not FactSales).
================================================================================
*/

USE ShopDB;
GO

-- [FA] توزیع کلی وضعیت سفارشات
-- [EN] Overall order status distribution
WITH FunnelCounts AS
(
    SELECT
        OrderStatus,
        COUNT(*) AS OrderCount
    FROM Sales.Orders
    GROUP BY OrderStatus
)
SELECT
    OrderStatus,
    OrderCount,
    ROUND(OrderCount * 100.0 / SUM(OrderCount) OVER (), 2) AS PctOfTotalOrders
FROM FunnelCounts
ORDER BY OrderCount DESC;
GO

-- [FA] قیف ترتیبی بر اساس وضعیت‌های واقعی موجود در پروژه
-- [EN] Sequential funnel using the project's real status values
SELECT N'1. در انتظار پرداخت' AS Stage, COUNT(*) AS OrderCount FROM Sales.Orders WHERE OrderStatus = N'در انتظار پرداخت'
UNION ALL
SELECT N'2. در انتظار بررسی',           COUNT(*) FROM Sales.Orders WHERE OrderStatus = N'در انتظار بررسی'
UNION ALL
SELECT N'3. تایید شده',                  COUNT(*) FROM Sales.Orders WHERE OrderStatus = N'تایید شده'
UNION ALL
SELECT N'4. ارسال شده',                  COUNT(*) FROM Sales.Orders WHERE OrderStatus = N'ارسال شده'
UNION ALL
SELECT N'5. تحویل شده',                  COUNT(*) FROM Sales.Orders WHERE OrderStatus = N'تحویل شده'
UNION ALL
SELECT N'6. لغو شده',                    COUNT(*) FROM Sales.Orders WHERE OrderStatus = N'لغو شده';
GO

/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 06_Views.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد View های OLTP برای گزارشات عملیاتی.
       این View ها مستقیماً روی جداول OLTP کار می‌کنند
       و برای نیازهای روزمره (نه تحلیل سنگین) طراحی شده‌اند.
  [EN] Creates OLTP Views for operational reporting.
       These views operate directly on OLTP tables
       and are designed for day-to-day needs (not heavy analytics).
--------------------------------------------------------------------------------
  Views:
    Sales.vw_OrderDetails       - اطلاعات کامل سفارش
    Analytics.vw_DailySales     - فروش روزانه
    Inventory.vw_CurrentStock   - موجودی فعلی محصولات
    Analytics.vw_TopProducts    - پرفروش‌ترین محصولات
    Analytics.vw_TopCustomers   - مشتریان برتر
    Sales.vw_OrderCurrentStatus - آخرین وضعیت سفارش
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- VIEW 1: Sales.vw_OrderDetails
-- [FA] اطلاعات کامل یک سفارش به همراه مشتری، محصول و آیتم‌ها
-- [EN] Full order details including customer, product, and line items
-- ============================================================
CREATE OR ALTER VIEW Sales.vw_OrderDetails
AS
SELECT
    o.OrderID,
    o.OrderDate,
    o.OrderStatus,
    o.OrderSource,

    -- [FA] اطلاعات مشتری
    -- [EN] Customer info
    c.CustomerID,
    c.FirstName,
    c.LastName,
    c.FirstName + N' ' + c.LastName   AS FullName,

    -- [FA] اطلاعات محصول و آیتم سفارش
    -- [EN] Product and order item info
    p.ProductID,
    p.ProductName,
    oi.Qty,
    oi.UnitPrice,
    oi.Qty * oi.UnitPrice              AS LineTotal,

    -- [FA] اطلاعات مالی سفارش
    -- [EN] Order financial summary
    o.SubTotalAmount,
    o.DiscountAmount,
    o.TaxAmount,
    o.ShippingCost,
    o.FinalAmount

FROM Sales.Orders o
INNER JOIN Crm.Customers       c  ON o.CustomerID  = c.CustomerID
INNER JOIN Sales.OrderItems    oi ON o.OrderID     = oi.OrderID
INNER JOIN Catalog.Products    p  ON oi.ProductID  = p.ProductID;
GO


-- ============================================================
-- VIEW 2: Analytics.vw_DailySales
-- [FA] خلاصه فروش روزانه: تعداد سفارش، آیتم، و درآمد
-- [EN] Daily sales summary: order count, items sold, revenue
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_DailySales
AS
SELECT
    CAST(o.OrderDate AS DATE)           AS SalesDate,
    COUNT(DISTINCT o.OrderID)           AS TotalOrders,
    SUM(oi.Qty)                         AS TotalItems,
    SUM(oi.Qty * oi.UnitPrice)          AS Revenue,
    SUM(o.DiscountAmount)               AS TotalDiscount,
    SUM(o.FinalAmount)                  AS NetRevenue

FROM Sales.Orders     o
INNER JOIN Sales.OrderItems oi ON o.OrderID = oi.OrderID
GROUP BY CAST(o.OrderDate AS DATE);
GO


-- ============================================================
-- VIEW 3: Inventory.vw_CurrentStock
-- [FA] موجودی فعلی هر محصول به تفکیک شعبه
--      شامل هشدار در صورت پایین بودن موجودی
-- [EN] Current stock level per product per branch
--      Includes low-stock warning flag
-- ============================================================
CREATE OR ALTER VIEW Inventory.vw_CurrentStock
AS
SELECT
    p.ProductID,
    p.ProductName,
    b.BranchID,
    b.BranchName,
    i.QuantityOnHand,
    p.MinStockLevel,

    -- [FA] هشدار موجودی پایین
    -- [EN] Low stock warning flag
    CASE
        WHEN i.QuantityOnHand <= p.MinStockLevel THEN 1
        ELSE 0
    END                                 AS IsLowStock

FROM Inventory.Inventory  i
INNER JOIN Catalog.Products  p ON i.ProductID = p.ProductID
INNER JOIN Admin.Branches    b ON i.BranchID  = b.BranchID;
GO


-- ============================================================
-- VIEW 4: Analytics.vw_TopProducts
-- [FA] پرفروش‌ترین محصولات بر اساس تعداد و درآمد
-- [EN] Top-selling products by quantity and revenue
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_TopProducts
AS
SELECT
    p.ProductID,
    p.ProductName,
    SUM(oi.Qty)                         AS TotalUnitsSold,
    SUM(oi.Qty * oi.UnitPrice)          AS TotalRevenue,
    COUNT(DISTINCT oi.OrderID)          AS TotalOrders

FROM Sales.OrderItems  oi
INNER JOIN Catalog.Products p ON oi.ProductID = p.ProductID
GROUP BY
    p.ProductID,
    p.ProductName;
GO


-- ============================================================
-- VIEW 5: Analytics.vw_TopCustomers
-- [FA] مشتریان برتر بر اساس تعداد سفارش و مجموع خرید
-- [EN] Top customers by order count and total spend
-- ============================================================
CREATE OR ALTER VIEW Analytics.vw_TopCustomers
AS
SELECT
    c.CustomerID,
    c.FirstName,
    c.LastName,
    c.FirstName + N' ' + c.LastName    AS FullName,
    c.CustomerTier,
    COUNT(DISTINCT o.OrderID)           AS TotalOrders,
    SUM(oi.Qty * oi.UnitPrice)          AS TotalSpent,
    AVG(o.FinalAmount)                  AS AvgOrderValue

FROM Crm.Customers      c
INNER JOIN Sales.Orders     o  ON c.CustomerID = o.CustomerID
INNER JOIN Sales.OrderItems oi ON o.OrderID    = oi.OrderID
GROUP BY
    c.CustomerID,
    c.FirstName,
    c.LastName,
    c.CustomerTier;
GO


-- ============================================================
-- VIEW 6: Sales.vw_OrderCurrentStatus
-- [FA] آخرین وضعیت هر سفارش از تاریخچه وضعیت‌ها
--      از ROW_NUMBER به جای Subquery برای عملکرد بهتر
-- [EN] Latest status for each order from status history
--      Uses ROW_NUMBER instead of subquery for better performance
-- ============================================================
CREATE OR ALTER VIEW Sales.vw_OrderCurrentStatus
AS
SELECT
    OrderID,
    NewStatus       AS CurrentStatus,
    ChangedAt       AS StatusUpdatedAt
FROM
(
    SELECT
        OrderID,
        NewStatus,
        ChangedAt,
        ROW_NUMBER() OVER (
            PARTITION BY OrderID
            ORDER BY ChangedAt DESC
        )           AS RowNum
    FROM Sales.OrderStatusHistory
) ranked
WHERE RowNum = 1;
GO

-- ============================================================
-- [FA] خلاصه
-- [EN] Summary
-- ============================================================
PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - All OLTP views created. / تمام View های OLTP ایجاد شدند.';
PRINT N'  Sales.vw_OrderDetails';
PRINT N'  Analytics.vw_DailySales';
PRINT N'  Inventory.vw_CurrentStock';
PRINT N'  Analytics.vw_TopProducts';
PRINT N'  Analytics.vw_TopCustomers';
PRINT N'  Sales.vw_OrderCurrentStatus';
PRINT N'============================================================';
GO

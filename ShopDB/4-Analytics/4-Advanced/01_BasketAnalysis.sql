/*
================================================================================
  ShopDW | Analytics - Market Basket Analysis | SQL Server 2019+
  File    : 01_BasketAnalysis.sql
  Layer   : 4-Analytics / 4-Advanced
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل سبد خرید: کدام محصولات اغلب با هم خریداری می‌شوند
       (Market Basket Analysis با Self-Join روی سفارش مشترک).
  [EN] Market Basket Analysis: which products are frequently bought
       together (self-join on shared order).
================================================================================
*/

USE ShopDW;
GO

WITH OrderProducts AS
(
    SELECT DISTINCT OrderID, ProductID, ProductName
    FROM Analytics.vw_SalesDetail
)
SELECT
    a.ProductName  AS ProductA,
    b.ProductName  AS ProductB,
    COUNT(DISTINCT a.OrderID) AS TimesBoughtTogether
FROM OrderProducts a
INNER JOIN OrderProducts b
    ON a.OrderID = b.OrderID
   AND a.ProductID < b.ProductID
GROUP BY a.ProductName, b.ProductName
HAVING COUNT(DISTINCT a.OrderID) >= 2
ORDER BY TimesBoughtTogether DESC;
GO

-- [FA] محبوب‌ترین جفت محصول (Top 20)
-- [EN] Top 20 most common product pairs
SELECT TOP 20
    a.ProductName  AS ProductA,
    b.ProductName  AS ProductB,
    COUNT(DISTINCT a.OrderID) AS TimesBoughtTogether
FROM (SELECT DISTINCT OrderID, ProductID, ProductName FROM Analytics.vw_SalesDetail) a
INNER JOIN (SELECT DISTINCT OrderID, ProductID, ProductName FROM Analytics.vw_SalesDetail) b
    ON a.OrderID = b.OrderID
   AND a.ProductID < b.ProductID
GROUP BY a.ProductName, b.ProductName
ORDER BY TimesBoughtTogether DESC;
GO

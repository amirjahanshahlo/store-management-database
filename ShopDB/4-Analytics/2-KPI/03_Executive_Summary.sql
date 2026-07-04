

USE ShopDW;
GO

/* BEST CUSTOMER */

SELECT TOP 1
    FullName,
    SUM(SalesAmount) AS TotalPurchase
FROM Analytics.vw_SalesDetail
GROUP BY FullName
ORDER BY TotalPurchase DESC;
GO


/* BEST PRODUCT */

SELECT TOP 1
    ProductName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY ProductName
ORDER BY Revenue DESC;
GO


/* BEST CATEGORY */

SELECT TOP 1
    CategoryName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY CategoryName
ORDER BY Revenue DESC;
GO


/* BEST BRANCH */

SELECT TOP 1
    BranchName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY BranchName
ORDER BY Revenue DESC;
GO


/* LOW PERFORMING PRODUCTS */

SELECT TOP 10
    ProductName,
    SUM(SalesAmount) AS Revenue
FROM Analytics.vw_SalesDetail
GROUP BY ProductName
ORDER BY Revenue ASC;
GO


/* CUSTOMER RETENTION INDICATOR */

SELECT
    FullName,
    COUNT(*) AS PurchaseCount
FROM Analytics.vw_SalesDetail
GROUP BY FullName
HAVING COUNT(*) > 1
ORDER BY PurchaseCount DESC;
GO




/*
================================================================================
  ShopDW | Analytics - Pareto (80/20) Analysis | SQL Server 2019+
  File    : 02_Pareto.sql
  Layer   : 4-Analytics / 4-Advanced
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل Pareto: کدام درصد از محصولات، ۸۰٪ از درآمد کل را ایجاد می‌کنند.
  [EN] Pareto Analysis: what percentage of products drive 80% of total revenue.
================================================================================
*/

USE ShopDW;
GO

WITH ProductRevenue AS
(
    SELECT
        ProductName,
        SUM(SalesAmount) AS Revenue
    FROM Analytics.vw_SalesDetail
    GROUP BY ProductName
),
Ranked AS
(
    SELECT
        ProductName,
        Revenue,
        ROW_NUMBER() OVER (ORDER BY Revenue DESC) AS Rank,
        SUM(Revenue) OVER (ORDER BY Revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeRevenue,
        SUM(Revenue) OVER ()                       AS GrandTotal,
        COUNT(*)     OVER ()                       AS TotalProducts
    FROM ProductRevenue
)
SELECT
    Rank,
    ProductName,
    Revenue,
    CumulativeRevenue,
    ROUND(CumulativeRevenue * 100.0 / GrandTotal, 2)  AS CumulativeRevenuePct,
    ROUND(Rank * 100.0 / TotalProducts, 2)            AS ProductPct,
    CASE
        WHEN CumulativeRevenue * 100.0 / GrandTotal <= 80 THEN N'Top 80% Revenue'
        ELSE N'Remaining 20%'
    END AS ParetoGroup
FROM Ranked
ORDER BY Rank;
GO

-- [FA] خلاصه: چند درصد محصولات، ۸۰٪ درآمد را تشکیل می‌دهند
-- [EN] Summary: what % of products make up 80% of revenue
WITH ProductRevenue AS
(
    SELECT ProductName, SUM(SalesAmount) AS Revenue
    FROM Analytics.vw_SalesDetail
    GROUP BY ProductName
),
Ranked AS
(
    SELECT
        ProductName, Revenue,
        ROW_NUMBER() OVER (ORDER BY Revenue DESC) AS Rank,
        SUM(Revenue) OVER (ORDER BY Revenue DESC ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS CumulativeRevenue,
        SUM(Revenue) OVER ()  AS GrandTotal,
        COUNT(*) OVER ()      AS TotalProducts
    FROM ProductRevenue
)
SELECT
    MIN(Rank)                                    AS ProductsNeededFor80Pct,
    MIN(TotalProducts)                           AS TotalProducts,
    ROUND(MIN(Rank) * 100.0 / MIN(TotalProducts), 2) AS PctOfProductsDriving80PctRevenue
FROM Ranked
WHERE CumulativeRevenue * 100.0 / GrandTotal <= 80;
GO

/*
================================================================================
  ShopDW | Analytics - Cohort Analysis | SQL Server 2019+
  File    : 02_Cohort.sql
  Layer   : 4-Analytics / 3-Customer
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل Cohort: گروه‌بندی مشتریان بر اساس ماه اولین خرید و ردیابی
       میزان فعالیت آن‌ها در ماه‌های بعدی.
  [EN] Cohort Analysis: group customers by their first purchase month
       and track activity in subsequent months.
================================================================================
*/

USE ShopDW;
GO

WITH FirstPurchase AS
(
    SELECT
        CustomerID,
        MIN(FullDate) AS CohortDate
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID
),
CohortData AS
(
    SELECT
        f.CustomerID,
        DATEFROMPARTS(YEAR(fp.CohortDate), MONTH(fp.CohortDate), 1)   AS CohortMonth,
        DATEFROMPARTS(YEAR(f.FullDate), MONTH(f.FullDate), 1)         AS ActivityMonth,
        f.SalesAmount
    FROM Analytics.vw_SalesDetail f
    INNER JOIN FirstPurchase fp ON f.CustomerID = fp.CustomerID
)
SELECT
    CohortMonth,
    DATEDIFF(MONTH, CohortMonth, ActivityMonth) AS MonthsSinceFirstPurchase,
    COUNT(DISTINCT CustomerID)                  AS ActiveCustomers,
    SUM(SalesAmount)                            AS Revenue
FROM CohortData
GROUP BY CohortMonth, DATEDIFF(MONTH, CohortMonth, ActivityMonth)
ORDER BY CohortMonth, MonthsSinceFirstPurchase;
GO

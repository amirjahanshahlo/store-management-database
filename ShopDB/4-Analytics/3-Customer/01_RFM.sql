/*
================================================================================
  ShopDW | Analytics - RFM Segmentation | SQL Server 2019+
  File    : 01_RFM.sql
  Layer   : 4-Analytics / 3-Customer
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] تحلیل RFM: بخش‌بندی مشتریان بر اساس Recency, Frequency, Monetary.
  [EN] RFM Analysis: customer segmentation by Recency, Frequency, Monetary.
================================================================================
*/

USE ShopDW;
GO

WITH RFM_Base AS
(
    SELECT
        CustomerID,
        FullName,
        DATEDIFF(DAY, MAX(FullDate), GETDATE()) AS Recency,
        COUNT(DISTINCT OrderID)                  AS Frequency,
        SUM(SalesAmount)                         AS Monetary
    FROM Analytics.vw_SalesDetail
    GROUP BY CustomerID, FullName
),
RFM_Scored AS
(
    SELECT
        *,
        NTILE(5) OVER (ORDER BY Recency DESC)   AS R_Score,
        NTILE(5) OVER (ORDER BY Frequency ASC)  AS F_Score,
        NTILE(5) OVER (ORDER BY Monetary ASC)   AS M_Score
    FROM RFM_Base
)
SELECT
    CustomerID,
    FullName,
    Recency,
    Frequency,
    Monetary,
    R_Score, F_Score, M_Score,
    (R_Score + F_Score + M_Score) AS RFM_Total,
    CASE
        WHEN (R_Score + F_Score + M_Score) >= 13 THEN N'Champions'
        WHEN (R_Score + F_Score + M_Score) >= 10 THEN N'Loyal Customers'
        WHEN (R_Score + F_Score + M_Score) >= 7  THEN N'Potential Loyalists'
        WHEN (R_Score + F_Score + M_Score) >= 4  THEN N'At Risk'
        ELSE N'Lost'
    END AS RFM_Segment
FROM RFM_Scored
ORDER BY RFM_Total DESC;
GO

/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 05_Indexes.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Index های جداول Fact و Dimension برای کوئری‌های تحلیلی Power BI.
       نکته: نسخه قبلی این فایل بدون پیشوند Schema نوشته شده بود
       (مثلاً FactSales به‌جای Dwh.FactSales) که به جدول اشتباه در
       dbo اشاره می‌کرد. در این نسخه همه ارجاعات اصلاح شده‌اند.
  [EN] Indexes on Fact and Dimension tables for Power BI analytical
       queries. Note: the previous version of this file omitted the
       schema prefix (e.g. FactSales instead of Dwh.FactSales), which
       pointed to a non-existent table in dbo. All references are
       corrected here.
================================================================================
*/

USE ShopDW;
GO

-- ============================================================
-- [FA] Index های FactSales
-- [EN] FactSales indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_FactSales_DateKey     ON Dwh.FactSales (DateKey);
CREATE NONCLUSTERED INDEX IX_FactSales_CustomerKey ON Dwh.FactSales (CustomerKey);
CREATE NONCLUSTERED INDEX IX_FactSales_ProductKey  ON Dwh.FactSales (ProductKey);
CREATE NONCLUSTERED INDEX IX_FactSales_BranchKey   ON Dwh.FactSales (BranchKey);
GO

-- [FA] Composite Index برای پرتکرارترین کوئری‌های BI
-- [EN] Composite index for the most common BI queries
CREATE NONCLUSTERED INDEX IX_FactSales_Analytics
    ON Dwh.FactSales (DateKey, ProductKey, BranchKey)
    INCLUDE (Qty, SalesAmount, FinalAmount, ProfitAmount);
GO

-- ============================================================
-- [FA] Index های FactReturns
-- [EN] FactReturns indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_FactReturns_DateKey     ON Dwh.FactReturns (DateKey);
CREATE NONCLUSTERED INDEX IX_FactReturns_CustomerKey ON Dwh.FactReturns (CustomerKey);
CREATE NONCLUSTERED INDEX IX_FactReturns_ProductKey  ON Dwh.FactReturns (ProductKey);
CREATE NONCLUSTERED INDEX IX_FactReturns_BranchKey   ON Dwh.FactReturns (BranchKey);
GO

-- ============================================================
-- [FA] Index های DimCustomer
-- [EN] DimCustomer indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_DimCustomer_CustomerID ON Dwh.DimCustomer (CustomerID);
CREATE NONCLUSTERED INDEX IX_DimCustomer_FullName   ON Dwh.DimCustomer (FullName);
GO

-- ============================================================
-- [FA] Index های DimProduct
-- [EN] DimProduct indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_DimProduct_ProductID    ON Dwh.DimProduct (ProductID);
CREATE NONCLUSTERED INDEX IX_DimProduct_ProductName  ON Dwh.DimProduct (ProductName);
CREATE NONCLUSTERED INDEX IX_DimProduct_CategoryName ON Dwh.DimProduct (CategoryName);
GO

-- ============================================================
-- [FA] Index های DimBranch
-- [EN] DimBranch indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_DimBranch_BranchID   ON Dwh.DimBranch (BranchID);
CREATE NONCLUSTERED INDEX IX_DimBranch_BranchName ON Dwh.DimBranch (BranchName);
GO

-- ============================================================
-- [FA] Index های DimDate
-- [EN] DimDate indexes
-- ============================================================
CREATE NONCLUSTERED INDEX IX_DimDate_FullDate   ON Dwh.DimDate (FullDate);
CREATE NONCLUSTERED INDEX IX_DimDate_YearMonth  ON Dwh.DimDate (Year, Month);
GO

PRINT N'[SUCCESS] ShopDW v5.0 - All DWH indexes created. / تمام Index های انبار داده ایجاد شدند.';
GO



SELECT * FROM Dwh.DimDate

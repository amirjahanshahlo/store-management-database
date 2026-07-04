/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 01_Create_Database.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد دیتابیس ShopDW (انبار داده مستقل از ShopDB) به همراه Schema های آن.
       ShopDW با معماری Star Schema طراحی شده: یک جدول Fact مرکزی
       (FactSales) به همراه FactReturns و چهار Dimension اصلی.
  [EN] Creates the ShopDW database (a data warehouse independent of ShopDB)
       along with its schemas. ShopDW follows a Star Schema architecture:
       one central fact table (FactSales) plus FactReturns and four core
       dimensions.
--------------------------------------------------------------------------------
  [FA] ترتیب اجرای لایه 3-DWH:
       01_Create_Database.sql  → 02_Dimensions.sql → 03_Facts.sql
       → 04_Populate_DimDate.sql → 05_Indexes.sql → 06_Views.sql
       → 07_Validation.sql
  [EN] Execution order for layer 3-DWH:
       01_Create_Database.sql  → 02_Dimensions.sql → 03_Facts.sql
       → 04_Populate_DimDate.sql → 05_Indexes.sql → 06_Views.sql
       → 07_Validation.sql
================================================================================
*/

USE master;
GO

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = N'ShopDW')
BEGIN
    ALTER DATABASE ShopDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ShopDW;
END
GO

CREATE DATABASE ShopDW
    COLLATE Persian_100_CI_AI;
GO

USE ShopDW;
GO

-- ============================================================================
-- [FA] Schema های ShopDW
--      Dwh        : جداول Dimension و Fact اصلی (Star Schema)
--      mart       : جداول تجمیعی آماده مصرف برای گزارش سریع (Data Marts)
--      audit      : لاگ اجرای ETL در سطح Data Warehouse
-- [EN] ShopDW Schemas
--      Dwh        : core Dimension and Fact tables (Star Schema)
--      mart       : pre-aggregated, consumption-ready tables (Data Marts)
--      audit      : ETL run logging at the Data Warehouse level
-- ============================================================================
CREATE SCHEMA Dwh;
GO
CREATE SCHEMA mart;
GO
CREATE SCHEMA audit;
GO

PRINT N'[SUCCESS] ShopDW v5.0 created. Schemas: Dwh, mart, audit.';
GO

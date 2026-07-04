/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 01_Create_Database.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ایجاد دیتابیس ShopDB و تمام Schema های مورد نیاز.
       این اسکریپت باید همیشه اولین اسکریپتی باشد که اجرا می‌شود.
  [EN] Creates the ShopDB database and all required schemas.
       This script must always be the first script executed.
--------------------------------------------------------------------------------
  [FA] ترتیب اجرای کامل پروژه (از صفر تا صد):
       1-OLTP      : 01 → 09   (دیتابیس عملیاتی)
       2-ETL       : 01 → 09   (لایه ETL: Staging + Procedures + Orchestration)
       3-DWH       : 01 → 07   (انبار داده و Star Schema)
       4-Analytics : 01 → 16   (View ها و کوئری‌های تحلیلی)
  [EN] Full project execution order (from scratch):
       1-OLTP      : 01 → 09   (Operational database)
       2-ETL       : 01 → 09   (ETL layer: Staging + Procedures + Orchestration)
       3-DWH       : 01 → 07   (Data warehouse and Star Schema)
       4-Analytics : 01 → 16   (Views and analytical queries)
================================================================================
*/

USE master;
GO

-- ============================================================================
-- [FA] حذف دیتابیس قبلی در صورت وجود (برای اجرای مجدد از صفر)
-- [EN] Drop existing database if present (for clean re-run from scratch)
-- ============================================================================
IF EXISTS (SELECT 1 FROM sys.databases WHERE name = N'ShopDB')
BEGIN
    ALTER DATABASE ShopDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ShopDB;
END
GO

-- ============================================================================
-- [FA] ایجاد دیتابیس با Collation فارسی (پشتیبانی صحیح از متن فارسی)
-- [EN] Create database with Persian collation (correct Persian text support)
-- ============================================================================
CREATE DATABASE ShopDB
    COLLATE Persian_100_CI_AI;
GO

USE ShopDB;
GO

-- ============================================================================
-- [FA] ایجاد Schema های لایه OLTP (هر Schema یک حوزه کسب‌وکار است)
-- [EN] Create OLTP-layer schemas (each schema represents one business domain)
-- ============================================================================
CREATE SCHEMA Hr;          -- [FA] منابع انسانی        [EN] Human Resources
GO
CREATE SCHEMA Crm;         -- [FA] مدیریت مشتریان      [EN] Customer Relationship Management
GO
CREATE SCHEMA Catalog;     -- [FA] کاتالوگ محصولات     [EN] Product Catalog
GO
CREATE SCHEMA Inventory;   -- [FA] انبارداری           [EN] Inventory Management
GO
CREATE SCHEMA Sales;       -- [FA] فروش                [EN] Sales
GO
CREATE SCHEMA Payment;     -- [FA] پرداخت              [EN] Payment
GO
CREATE SCHEMA Shipping;    -- [FA] ارسال               [EN] Shipping
GO
CREATE SCHEMA Returns;     -- [FA] مرجوعی              [EN] Returns
GO
CREATE SCHEMA Marketing;   -- [FA] بازاریابی           [EN] Marketing
GO
CREATE SCHEMA Admin;       -- [FA] مدیریت و Audit      [EN] Administration & Audit
GO
CREATE SCHEMA Meta;        -- [FA] فراداده (Data Dictionary)   [EN] Metadata / Data Dictionary
GO
CREATE SCHEMA Analytics;   -- [FA] View های گزارش عملیاتی      [EN] Operational reporting views
GO
CREATE SCHEMA Stg;         -- [FA] لایه میانی ETL      [EN] ETL Staging layer
GO

PRINT N'[OK] ShopDB v5.0 created. All schemas ready: Hr, Crm, Catalog, Inventory, Sales, Payment, Shipping, Returns, Marketing, Admin, Meta, Analytics, Stg';
GO

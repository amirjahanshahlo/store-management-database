/*
================================================================================
  ShopDB / ShopDW | Full Project Reset | SQL Server 2019+
  File    : 00_DROP_ALL.sql
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] حذف کامل ShopDB و ShopDW تا پروژه بتواند از صفر دوباره اجرا شود.
       این فایل را قبل از اجرای کامل مجدد پروژه اجرا کنید، یا برای
       پاک کردن کامل محیط Demo.
  [EN] Fully drops ShopDB and ShopDW so the project can be re-run from
       scratch. Run this before re-executing the full project, or to
       fully clean up a demo environment.
--------------------------------------------------------------------------------
  [FA] هشدار: این عملیات غیرقابل بازگشت است و تمام داده‌ها را حذف می‌کند.
  [EN] Warning: this operation is irreversible and deletes all data.
================================================================================
*/

USE master;
GO

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = N'ShopDW')
BEGIN
    ALTER DATABASE ShopDW SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ShopDW;
    PRINT N'[OK] ShopDW dropped.';
END
GO

IF EXISTS (SELECT 1 FROM sys.databases WHERE name = N'ShopDB')
BEGIN
    ALTER DATABASE ShopDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE ShopDB;
    PRINT N'[OK] ShopDB dropped.';
END
GO

-- [FA] حذف Login های سطح سرور که در 12_User_Management.sql ساخته شدند (اختیاری)
-- [EN] Drop server-level logins created in 12_User_Management.sql (optional)
IF EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'BIUser')
    DROP LOGIN BIUser;
IF EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'ETLUser')
    DROP LOGIN ETLUser;
IF EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'PowerBIServiceUser')
    DROP LOGIN PowerBIServiceUser;
GO

-- [FA] حذف SQL Server Agent Job (اختیاری، اگر 02_Agent_Job_Setup.sql اجرا شده بود)
-- [EN] Drop the SQL Server Agent Job (optional, if 02_Agent_Job_Setup.sql had run)
IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'ShopDB_Nightly_ETL')
    EXEC msdb.dbo.sp_delete_job @job_name = N'ShopDB_Nightly_ETL';
GO

PRINT N'[SUCCESS] Project fully reset. You can now re-run from 1-OLTP/01_Create_Database.sql.';
GO

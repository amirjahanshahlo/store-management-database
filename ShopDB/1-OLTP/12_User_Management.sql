/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 12_User_Management.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] مدیریت کاربران، Role های امنیتی، و Row-Level Security برای ShopDB.
       این اسکریپت سه نقش استاندارد می‌سازد که در هر پروژه واقعی لازم است:
         1. ReadOnlyRole  - برای گزارش‌گیری و Power BI (فقط SELECT)
         2. ETLRole       - برای فرآیند ETL (دسترسی به Stg و اجرای Procedure)
         3. PowerBIRole   - دسترسی فقط به Schema گزارشی (Analytics)
  [EN] User, security-role, and Row-Level Security management for ShopDB.
       This script creates three standard roles needed in any real project:
         1. ReadOnlyRole  - for reporting / Power BI (SELECT only)
         2. ETLRole       - for the ETL process (Stg access + EXEC procs)
         3. PowerBIRole   - read-only access limited to reporting schema
--------------------------------------------------------------------------------
  [FA] هشدار امنیتی: رمزهای عبور زیر فقط برای محیط تمرینی/Demo هستند.
       در محیط Production همیشه از رمزهای قوی و منحصر به فرد و از
       Azure Key Vault یا ابزار مشابه برای نگهداری آن‌ها استفاده کنید.
  [EN] Security warning: the passwords below are for practice/demo only.
       In production always use strong, unique passwords and a secrets
       manager such as Azure Key Vault.
================================================================================
*/

USE ShopDB;
GO

-- ============================================================================
-- [FA] گروه ۱: نقش ReadOnly - برای گزارش‌گیری عمومی
-- [EN] GROUP 1: ReadOnly role - for general reporting
-- ============================================================================
BEGIN TRANSACTION T_Role_ReadOnly;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'ReadOnlyRole' AND type = 'R')
        CREATE ROLE ReadOnlyRole;

    -- [FA] دسترسی SELECT روی تمام Schema های گزارشی
    -- [EN] Grant SELECT on all reporting schemas
    GRANT SELECT ON SCHEMA::Analytics TO ReadOnlyRole;
    GRANT SELECT ON SCHEMA::Sales     TO ReadOnlyRole;
    GRANT SELECT ON SCHEMA::Catalog   TO ReadOnlyRole;
    GRANT SELECT ON SCHEMA::Crm       TO ReadOnlyRole;

    COMMIT TRANSACTION T_Role_ReadOnly;
    PRINT N'[OK] ReadOnlyRole created/configured. / نقش فقط-خواندن ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Role_ReadOnly;
    PRINT N'[ERROR] ReadOnlyRole setup failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================================
-- [FA] گروه ۲: نقش ETL - برای فرآیند Extract-Transform-Load
-- [EN] GROUP 2: ETL role - for the Extract-Transform-Load process
-- ============================================================================
BEGIN TRANSACTION T_Role_ETL;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'ETLRole' AND type = 'R')
        CREATE ROLE ETLRole;

    -- [FA] دسترسی کامل به Schema لایه میانی Staging
    -- [EN] Full access to the Staging schema
    GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::Stg TO ETLRole;

    -- [FA] اجرای Procedure های ETL (Stored Procedure های لایه 2-ETL)
    -- [EN] Permission to execute ETL stored procedures
    GRANT EXECUTE ON SCHEMA::Stg TO ETLRole;

    COMMIT TRANSACTION T_Role_ETL;
    PRINT N'[OK] ETLRole created/configured. / نقش ETL ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Role_ETL;
    PRINT N'[ERROR] ETLRole setup failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================================
-- [FA] گروه ۳: نقش PowerBI - محدود به Schema گزارشی Analytics
-- [EN] GROUP 3: PowerBI role - limited to the Analytics reporting schema
-- ============================================================================
BEGIN TRANSACTION T_Role_PowerBI;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'PowerBIRole' AND type = 'R')
        CREATE ROLE PowerBIRole;

    -- [FA] بهترین حالت برای اتصال Power BI: فقط دسترسی به View های گزارشی
    -- [EN] Best practice for Power BI connections: access only to reporting views
    GRANT SELECT ON SCHEMA::Analytics TO PowerBIRole;

    COMMIT TRANSACTION T_Role_PowerBI;
    PRINT N'[OK] PowerBIRole created/configured. / نقش Power BI ایجاد شد.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Role_PowerBI;
    PRINT N'[ERROR] PowerBIRole setup failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================================
-- [FA] گروه ۴: ساخت Login ها و User ها و عضویت در Role ها
--      نکته: این بخش را در صورت اجرا در محیط بدون دسترسی sysadmin،
--      یا اگر این Login ها قبلاً وجود دارند، می‌توان نادیده گرفت.
-- [EN] GROUP 4: Create logins/users and assign them to roles.
--      Note: skip this section if running without sysadmin rights,
--      or if these logins already exist.
-- ============================================================================
BEGIN TRANSACTION T_Users;
BEGIN TRY

    -- [FA] کاربر گزارش‌گیری (BI Analyst)
    -- [EN] Reporting user (BI Analyst)
    IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'BIUser')
        CREATE LOGIN BIUser WITH PASSWORD = 'Ch@ngeMe_BI_2026!';

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'BIUser')
        CREATE USER BIUser FOR LOGIN BIUser;

    IF NOT EXISTS (SELECT 1 FROM sys.database_role_members drm
                   JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
                   JOIN sys.database_principals m ON drm.member_principal_id = m.principal_id
                   WHERE r.name = 'ReadOnlyRole' AND m.name = 'BIUser')
        ALTER ROLE ReadOnlyRole ADD MEMBER BIUser;

    -- [FA] کاربر فرآیند ETL
    -- [EN] ETL process user
    IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'ETLUser')
        CREATE LOGIN ETLUser WITH PASSWORD = 'Ch@ngeMe_ETL_2026!';

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'ETLUser')
        CREATE USER ETLUser FOR LOGIN ETLUser;

    IF NOT EXISTS (SELECT 1 FROM sys.database_role_members drm
                   JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
                   JOIN sys.database_principals m ON drm.member_principal_id = m.principal_id
                   WHERE r.name = 'ETLRole' AND m.name = 'ETLUser')
        ALTER ROLE ETLRole ADD MEMBER ETLUser;

    -- [FA] کاربر اتصال Power BI
    -- [EN] Power BI connection user
    IF NOT EXISTS (SELECT 1 FROM sys.server_principals WHERE name = 'PowerBIServiceUser')
        CREATE LOGIN PowerBIServiceUser WITH PASSWORD = 'Ch@ngeMe_PBI_2026!';

    IF NOT EXISTS (SELECT 1 FROM sys.database_principals WHERE name = 'PowerBIServiceUser')
        CREATE USER PowerBIServiceUser FOR LOGIN PowerBIServiceUser;

    IF NOT EXISTS (SELECT 1 FROM sys.database_role_members drm
                   JOIN sys.database_principals r ON drm.role_principal_id = r.principal_id
                   JOIN sys.database_principals m ON drm.member_principal_id = m.principal_id
                   WHERE r.name = 'PowerBIRole' AND m.name = 'PowerBIServiceUser')
        ALTER ROLE PowerBIRole ADD MEMBER PowerBIServiceUser;

    COMMIT TRANSACTION T_Users;
    PRINT N'[OK] Logins/users created and assigned to roles. / کاربران ایجاد و به نقش‌ها اضافه شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Users;
    PRINT N'[ERROR] User/login setup failed: ' + ERROR_MESSAGE();
    PRINT N'[INFO] This step requires sysadmin / ALTER ANY LOGIN permission - safe to skip in restricted environments.';
END CATCH
GO

-- ============================================================================
-- [FA] گروه ۵: Row-Level Security نمونه — هر کاربر فقط داده شعبه خودش را ببیند
--      این یک نمونه آموزشی است؛ Security.UserBranchAccess باید توسط
--      مدیر سیستم با داده واقعی پر شود.
-- [EN] GROUP 5: Sample Row-Level Security — each user only sees their
--      own branch's data. This is an educational example; the
--      Security.UserBranchAccess table must be populated by an admin
--      with real mapping data.
-- ============================================================================
BEGIN TRANSACTION T_RLS;
BEGIN TRY

    IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'Security')
        EXEC('CREATE SCHEMA Security');

    IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'UserBranchAccess' AND schema_id = SCHEMA_ID('Security'))
    BEGIN
        CREATE TABLE Security.UserBranchAccess
        (
            UserName    NVARCHAR(100)   NOT NULL,
            BranchID    INT             NOT NULL,
            CONSTRAINT PK_UserBranchAccess PRIMARY KEY (UserName, BranchID)
        );
    END

    COMMIT TRANSACTION T_RLS;
    PRINT N'[OK] Security.UserBranchAccess table ready. / جدول دسترسی شعبه آماده است.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_RLS;
    PRINT N'[ERROR] RLS table setup failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

-- ============================================================================
-- [FA] تابع امنیتی Inline Table-Valued Function برای RLS
--      نکته فنی: تابع RLS باید SELECT با FROM جدول واقعی داشته باشد
--      (نسخه قبلی این پروژه از "SELECT 1 WHERE EXISTS" بدون FROM
--      استفاده کرده بود که از نظر Syntax نامعتبر است).
-- [EN] Inline table-valued security function for RLS.
--      Technical note: an RLS predicate function must SELECT from a
--      real table (the previous version of this project incorrectly
--      used "SELECT 1 WHERE EXISTS" without a FROM clause).
-- ============================================================================
CREATE OR ALTER FUNCTION Security.fn_BranchSecurityPredicate
(
    @BranchID INT
)
RETURNS TABLE
WITH SCHEMABINDING
AS
RETURN
    SELECT 1 AS fn_securitypredicate_result
    FROM Security.UserBranchAccess AS uba
    WHERE uba.BranchID = @BranchID
      AND uba.UserName = USER_NAME();
GO

-- ============================================================================
-- [FA] Security Policy نمونه — غیرفعال به‌صورت پیش‌فرض
--      چرا غیرفعال؟ چون اگر Security.UserBranchAccess خالی باشد
--      (مثلاً در محیط Demo)، فعال‌سازی این Policy باعث می‌شود
--      هیچ کاربری (غیر از dbo) هیچ ردیفی از Sales.Orders را نبیند.
--      مدیر سیستم باید بعد از پر کردن جدول دسترسی، Policy را فعال کند:
--        ALTER SECURITY POLICY Security.BranchAccessPolicy WITH (STATE = ON);
-- [EN] Sample Security Policy — disabled by default.
--      Why disabled? If Security.UserBranchAccess is empty (e.g. in a
--      demo environment), enabling this policy would hide every row
--      of Sales.Orders from every non-dbo user.
--      An admin should enable it after populating the access table:
--        ALTER SECURITY POLICY Security.BranchAccessPolicy WITH (STATE = ON);
-- ============================================================================
IF NOT EXISTS (SELECT 1 FROM sys.security_policies WHERE name = 'BranchAccessPolicy')
BEGIN
    EXEC('
        CREATE SECURITY POLICY Security.BranchAccessPolicy
        ADD FILTER PREDICATE Security.fn_BranchSecurityPredicate(BranchID)
        ON Sales.Orders
        WITH (STATE = OFF);
    ');
END
GO

PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - User management & security ready.';
PRINT N'  Roles   : ReadOnlyRole, ETLRole, PowerBIRole';
PRINT N'  Logins  : BIUser, ETLUser, PowerBIServiceUser';
PRINT N'  RLS     : Security.BranchAccessPolicy (currently OFF)';
PRINT N'============================================================';
GO

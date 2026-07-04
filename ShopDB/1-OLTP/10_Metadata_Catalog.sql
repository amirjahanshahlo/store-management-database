/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 10_Metadata_Catalog.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] جداول Meta (Data Dictionary) برای مستندسازی خودکار ساختار دیتابیس.
       این جداول در همان دیتابیس ShopDB (Schema = Meta) باقی می‌مانند —
       ساخت یک دیتابیس جدا (AdminDB) برای این منظور غیرضروری و باعث
       پیچیدگی بی‌مورد در اتصال‌ها می‌شود.
  [EN] Meta (Data Dictionary) tables for self-documenting the database
       structure. These tables live inside ShopDB itself (Schema = Meta) —
       creating a separate database (AdminDB) for this purpose would add
       unnecessary connection complexity.
--------------------------------------------------------------------------------
  [FA] جداول:
  [EN] Tables:
    Meta.TableCatalog       - [FA] فهرست تمام جداول مهم پروژه با نوع و منبع
    Meta.ColumnCatalog      - [FA] فهرست ستون‌های هر جدول با توضیح
    Meta.BusinessRules      - [FA] قوانین کیفیت داده قابل تعریف
    Meta.LoadConfiguration  - [FA] تنظیمات زمان‌بندی بارگذاری ETL هر جدول
================================================================================
*/

USE ShopDB;
GO

BEGIN TRANSACTION T_Meta;
BEGIN TRY

/* ============================================================================
   Meta.TableCatalog
   ─────────────────────────────────────────────────────────────────────────────
   [FA] فهرست مرکزی تمام جداول مهم پروژه (OLTP، Staging، DWH) به همراه نوع
        و سیستم منبع آن‌ها. برای مستندسازی خودکار و Data Governance.
   [EN] Central catalog of all important project tables (OLTP, Staging, DWH)
        along with their type and source system. Used for self-documentation
        and Data Governance.
============================================================================ */
CREATE TABLE Meta.TableCatalog
(
    TableCatalogID  INT             IDENTITY(1,1)   NOT NULL,
    SchemaName      NVARCHAR(100)                   NOT NULL,
    TableName       NVARCHAR(200)                   NOT NULL,
    TableType       VARCHAR(50)                     NOT NULL,   -- [FA] Fact / Dimension / Stage / OLTP / Lookup
    SourceSystem    NVARCHAR(100)                       NULL,
    LoadType        VARCHAR(50)                         NULL,   -- [FA] Full / Incremental / CDC / SCD2
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_TableCatalog_IsActive DEFAULT 1,
    Description     NVARCHAR(1000)                      NULL,
    CreatedDate     DATETIME2(0)                    NOT NULL  CONSTRAINT DF_TableCatalog_Created  DEFAULT SYSDATETIME(),

    CONSTRAINT PK_TableCatalog PRIMARY KEY (TableCatalogID),
    CONSTRAINT UQ_TableCatalog_Schema_Table UNIQUE (SchemaName, TableName)
);

/* ============================================================================
   Meta.ColumnCatalog
   ─────────────────────────────────────────────────────────────────────────────
   [FA] جزئیات هر ستون برای هر جدول کاتالوگ‌شده (نوع، Nullability، توضیح).
   [EN] Per-column details for each cataloged table (type, nullability, description).
============================================================================ */
CREATE TABLE Meta.ColumnCatalog
(
    ColumnCatalogID INT             IDENTITY(1,1)   NOT NULL,
    TableCatalogID  INT                             NOT NULL,
    ColumnName      NVARCHAR(200)                   NOT NULL,
    DataType        NVARCHAR(100)                   NOT NULL,
    MaxLength       INT                                 NULL,
    IsNullable      BIT                             NOT NULL,
    IsPrimaryKey    BIT                             NOT NULL  CONSTRAINT DF_ColumnCatalog_PK        DEFAULT 0,
    IsBusinessKey   BIT                             NOT NULL  CONSTRAINT DF_ColumnCatalog_BizKey    DEFAULT 0,
    IsSensitive     BIT                             NOT NULL  CONSTRAINT DF_ColumnCatalog_Sensitive DEFAULT 0,
    Description     NVARCHAR(1000)                      NULL,
    CreatedDate     DATETIME2(0)                    NOT NULL  CONSTRAINT DF_ColumnCatalog_Created   DEFAULT SYSDATETIME(),

    CONSTRAINT PK_ColumnCatalog PRIMARY KEY (ColumnCatalogID),
    CONSTRAINT FK_ColumnCatalog_TableCatalog
        FOREIGN KEY (TableCatalogID)
        REFERENCES Meta.TableCatalog (TableCatalogID)
);

/* ============================================================================
   Meta.BusinessRules
   ─────────────────────────────────────────────────────────────────────────────
   [FA] قوانین کیفیت داده قابل تعریف برای هر ستون (مثلاً فرمت ایمیل،
        بازه قیمت مجاز). توسط Data Quality Framework در لایه ETL خوانده می‌شود.
   [EN] Configurable data-quality rules per column (e.g. email format,
        valid price range). Consumed by the ETL Data Quality Framework.
============================================================================ */
CREATE TABLE Meta.BusinessRules
(
    RuleID          INT             IDENTITY(1,1)   NOT NULL,
    TableCatalogID  INT                             NOT NULL,
    ColumnName      NVARCHAR(200)                       NULL,
    RuleName        NVARCHAR(200)                   NOT NULL,
    RuleType        VARCHAR(100)                    NOT NULL,   -- [FA] NOT_NULL / RANGE / REGEX / UNIQUE / CUSTOM
    RuleExpression  NVARCHAR(MAX)                   NOT NULL,
    ErrorMessage    NVARCHAR(1000)                      NULL,
    SeverityLevel   VARCHAR(50)                     NOT NULL  CONSTRAINT DF_BizRules_Severity DEFAULT 'Medium',  -- Low/Medium/High/Critical
    IsActive        BIT                             NOT NULL  CONSTRAINT DF_BizRules_IsActive DEFAULT 1,
    CreatedDate     DATETIME2(0)                    NOT NULL  CONSTRAINT DF_BizRules_Created  DEFAULT SYSDATETIME(),

    CONSTRAINT PK_BusinessRules PRIMARY KEY (RuleID),
    CONSTRAINT FK_BusinessRules_TableCatalog
        FOREIGN KEY (TableCatalogID)
        REFERENCES Meta.TableCatalog (TableCatalogID),
    CONSTRAINT CK_BusinessRules_Severity
        CHECK (SeverityLevel IN ('Low', 'Medium', 'High', 'Critical'))
);

/* ============================================================================
   Meta.LoadConfiguration
   ─────────────────────────────────────────────────────────────────────────────
   [FA] تنظیمات زمان‌بندی و راهبرد بارگذاری ETL برای هر جدول کاتالوگ‌شده.
        توسط SQL Server Agent Job خوانده می‌شود تا بداند هر جدول هر چند
        وقت یک‌بار و با چه راهبردی باید بارگذاری شود.
   [EN] ETL load scheduling and strategy settings per cataloged table.
        Read by the SQL Server Agent Job to determine how and when
        each table should be refreshed.
============================================================================ */
CREATE TABLE Meta.LoadConfiguration
(
    LoadConfigID    INT             IDENTITY(1,1)   NOT NULL,
    TableCatalogID  INT                             NOT NULL,
    ProcedureName   NVARCHAR(300)                   NOT NULL,
    LoadFrequency   VARCHAR(50)                     NOT NULL,   -- [FA] Daily / Hourly / Weekly
    LoadStrategy    VARCHAR(50)                     NOT NULL,   -- [FA] Full / Incremental / SCD2
    BatchSize       INT                                 NULL,
    LastLoadDate    DATETIME2(0)                        NULL,
    NextLoadDate    DATETIME2(0)                        NULL,
    IsEnabled       BIT                             NOT NULL  CONSTRAINT DF_LoadConfig_Enabled  DEFAULT 1,
    TimeoutSeconds  INT                                 NULL,
    RetryCount      INT                             NOT NULL  CONSTRAINT DF_LoadConfig_Retry     DEFAULT 0,
    CreatedDate     DATETIME2(0)                    NOT NULL  CONSTRAINT DF_LoadConfig_Created   DEFAULT SYSDATETIME(),

    CONSTRAINT PK_LoadConfiguration PRIMARY KEY (LoadConfigID),
    CONSTRAINT FK_LoadConfiguration_TableCatalog
        FOREIGN KEY (TableCatalogID)
        REFERENCES Meta.TableCatalog (TableCatalogID)
);

    COMMIT TRANSACTION T_Meta;
    PRINT N'[OK] Meta-data catalog tables created. / جداول فراداده ایجاد شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Meta;
    PRINT N'[ERROR] Meta-data catalog creation failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO

PRINT N'[SUCCESS] ShopDB v5.0 - Meta schema ready: TableCatalog, ColumnCatalog, BusinessRules, LoadConfiguration.';
GO

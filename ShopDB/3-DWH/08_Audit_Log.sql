/*
================================================================================
  ShopDW | Data Warehouse | SQL Server 2019+
  File    : 08_Audit_Log.sql
  Layer   : 3-DWH
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] جدول لاگ اجرای ETL در سطح Data Warehouse (Schema audit).
       این جدول فقط تعریف می‌شود — هیچ داده نمونه ساختگی درج نمی‌شود.
       پر شدن آن بر عهده Procedure های واقعی ETL (در 2-ETL/2-Procedures
       و 2-ETL/3-Orchestration) است.
  [EN] ETL run log table at the Data Warehouse level (audit schema).
       This table is only defined here — no fabricated sample rows are
       inserted. Populating it is the responsibility of the real ETL
       procedures (in 2-ETL/2-Procedures and 2-ETL/3-Orchestration).
================================================================================
*/

USE ShopDW;
GO

IF NOT EXISTS (SELECT 1 FROM sys.tables WHERE name = 'ETL_RunLog' AND schema_id = SCHEMA_ID('audit'))
BEGIN
    CREATE TABLE audit.ETL_RunLog
    (
        ETLRunID            BIGINT          IDENTITY(1,1)   NOT NULL,
        PackageName         VARCHAR(200)                    NOT NULL,
        TableName           VARCHAR(200)                        NULL,
        LoadType            VARCHAR(50)                         NULL,   -- [FA] Full / Incremental / SCD2
        StartTime           DATETIME2(0)                    NOT NULL,
        EndTime             DATETIME2(0)                        NULL,
        DurationSeconds     AS DATEDIFF(SECOND, StartTime, EndTime),
        RowsRead            INT                                 NULL,
        RowsInserted        INT                                 NULL,
        RowsUpdated         INT                                 NULL,
        RowsDeleted         INT                                 NULL,
        Status              VARCHAR(20)                     NOT NULL    CONSTRAINT DF_ETLRunLog_Status DEFAULT 'Running',
        ErrorMessage        NVARCHAR(MAX)                       NULL,
        ExecutedBy          VARCHAR(100)                        NULL    CONSTRAINT DF_ETLRunLog_User DEFAULT SUSER_NAME(),
        CreatedDate         DATETIME2(0)                    NOT NULL    CONSTRAINT DF_ETLRunLog_Created DEFAULT SYSDATETIME(),

        CONSTRAINT PK_ETL_RunLog PRIMARY KEY (ETLRunID),
        CONSTRAINT CK_ETLRunLog_Status CHECK (Status IN ('Running', 'Success', 'Failed'))
    );

    CREATE INDEX IX_ETL_RunLog_Package ON audit.ETL_RunLog (PackageName, StartTime DESC);

    PRINT N'[OK] audit.ETL_RunLog created.';
END
GO

PRINT N'[SUCCESS] ShopDW v5.0 - DWH-level audit logging ready. / لاگ سطح انبار داده آماده است.';
GO

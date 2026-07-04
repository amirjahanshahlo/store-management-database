/*
================================================================================
  ShopDB/ShopDW | ETL Orchestration | SQL Server 2019+
  File    : 02_Agent_Job_Setup.sql
  Layer   : 2-ETL / 3-Orchestration
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] ساخت SQL Server Agent Job برای اجرای خودکار شبانه کل Pipeline.
       اصلاحات نسبت به نسخه قبلی:
         - نام دیتابیس ShopDWH (که هرگز ساخته نشد) به ShopDW اصلاح شد
         - نام Procedure ها با نسخه واقعی 2-Procedures هماهنگ شدند
         - ۷ Job پراکنده به یک Job واحد چندمرحله‌ای با ترتیب صحیح
           تبدیل شدند تا وابستگی بین مراحل تضمین شود
  [EN] Creates a SQL Server Agent Job for automated nightly execution
       of the full pipeline.
       Fixes vs the previous version:
         - Database name ShopDWH (never created) corrected to ShopDW
         - Procedure names aligned with the real 2-Procedures versions
         - 7 scattered jobs consolidated into one multi-step job with
           correct ordering to guarantee step dependencies
--------------------------------------------------------------------------------
  [FA] هشدار: این اسکریپت نیاز به SQL Server Agent فعال و دسترسی
       SQLAgentOperatorRole یا بالاتر دارد.
  [EN] Warning: this script requires an active SQL Server Agent and
       SQLAgentOperatorRole permission or higher.
================================================================================
*/

USE msdb;
GO

IF EXISTS (SELECT 1 FROM msdb.dbo.sysjobs WHERE name = N'ShopDB_Nightly_ETL')
    EXEC msdb.dbo.sp_delete_job @job_name = N'ShopDB_Nightly_ETL';
GO

EXEC dbo.sp_add_job
    @job_name = N'ShopDB_Nightly_ETL',
    @description = N'Full nightly ETL: OLTP -> Staging -> Dimensions -> Facts -> Marts';
GO

-- ============================================================
-- STEP 1: Load Staging
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 1,
    @step_name = N'01 - Load Staging',
    @subsystem = N'TSQL',
    @database_name = N'ShopDB',
    @command = N'EXEC Stg.usp_LoadAllStaging;',
    @on_success_action = 3,   -- Go to next step
    @on_fail_action    = 2;   -- Quit job reporting failure
GO

-- ============================================================
-- STEP 2: Data Quality Check
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 2,
    @step_name = N'02 - Data Quality Check',
    @subsystem = N'TSQL',
    @database_name = N'ShopDB',
    @command = N'
        DECLARE @BatchID INT = CAST(FORMAT(GETDATE(), ''yyyyMMdd'') AS INT);
        EXEC Stg.usp_DataQualityCheck @BatchID = @BatchID;
    ',
    @on_success_action = 3,
    @on_fail_action    = 2;
GO

-- ============================================================
-- STEP 3: Load Dimensions
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 3,
    @step_name = N'03 - Load Dimensions',
    @subsystem = N'TSQL',
    @database_name = N'ShopDW',
    @command = N'EXEC Dwh.usp_LoadAllDimensions;',
    @on_success_action = 3,
    @on_fail_action    = 2;
GO

-- ============================================================
-- STEP 4: Load Facts
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 4,
    @step_name = N'04 - Load Facts',
    @subsystem = N'TSQL',
    @database_name = N'ShopDW',
    @command = N'EXEC Dwh.usp_LoadAllFacts;',
    @on_success_action = 3,
    @on_fail_action    = 2;
GO

-- ============================================================
-- STEP 5: Refresh Marts
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 5,
    @step_name = N'05 - Refresh Data Marts',
    @subsystem = N'TSQL',
    @database_name = N'ShopDW',
    @command = N'EXEC mart.usp_LoadAllMarts;',
    @on_success_action = 1,   -- Quit reporting success
    @on_fail_action    = 2;
GO

-- ============================================================
-- STEP 6: Negative Sales Guard (sanity check, fails the job if tripped)
-- ============================================================
EXEC sp_add_jobstep
    @job_name  = N'ShopDB_Nightly_ETL',
    @step_id   = 6,
    @step_name = N'06 - Negative Sales Guard',
    @subsystem = N'TSQL',
    @database_name = N'ShopDW',
    @command = N'
        IF EXISTS (SELECT 1 FROM Dwh.FactSales WHERE SalesAmount < 0)
            THROW 50001, N''Negative SalesAmount detected in FactSales.'', 1;
    ',
    @on_success_action = 1,
    @on_fail_action    = 2;
GO

EXEC sp_update_job
    @job_name = N'ShopDB_Nightly_ETL',
    @start_step_id = 1;
GO

EXEC sp_add_jobschedule
    @job_name = N'ShopDB_Nightly_ETL',
    @name = N'Nightly_1AM',
    @freq_type = 4,             -- Daily
    @freq_interval = 1,
    @active_start_time = 010000;
GO

EXEC sp_add_jobserver
    @job_name = N'ShopDB_Nightly_ETL';
GO

PRINT N'[SUCCESS] SQL Server Agent Job "ShopDB_Nightly_ETL" created (runs daily at 1:00 AM).';
GO

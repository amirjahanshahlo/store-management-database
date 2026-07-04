/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 02_Index_Staging.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Index های لایه Staging برای سرعت‌بخشی به عملیات ETL (JOIN, MERGE).
  [EN] Indexes for the Staging layer to speed up ETL operations (JOIN, MERGE).
================================================================================
*/

USE ShopDB;
GO



-- ============================================================
-- [FA] Index های Staging برای سرعت عملیات ETL
-- [EN] Staging indexes for ETL performance
-- ============================================================
BEGIN TRANSACTION T_Stg_IX;
BEGIN TRY

    CREATE INDEX IX_Stg_Customers_BatchStatus
        ON Stg.Stg_Customers (ETL_BatchID, ETL_Status);

    CREATE INDEX IX_Stg_Products_BatchStatus
        ON Stg.Stg_Products  (ETL_BatchID, ETL_Status);

    CREATE INDEX IX_Stg_Orders_CustomerID
        ON Stg.Stg_Orders    (CustomerID);

    CREATE INDEX IX_Stg_Orders_BatchStatus
        ON Stg.Stg_Orders    (ETL_BatchID, ETL_Status);

    CREATE INDEX IX_Stg_OrderItems_OrderID
        ON Stg.Stg_OrderItems (OrderID);

    CREATE INDEX IX_Stg_OrderItems_ProductID
        ON Stg.Stg_OrderItems (ProductID);

    CREATE INDEX IX_Stg_OrderItems_BatchStatus
        ON Stg.Stg_OrderItems (ETL_BatchID, ETL_Status);

    CREATE INDEX IX_Stg_ETL_Log_BatchStep
        ON Stg.Stg_ETL_Log   (BatchID, StepName);

    -- [FA] Index های دو جدول جدید (Branches و FactSales)
    -- [EN] Indexes for the two new tables (Branches and FactSales)
    CREATE INDEX IX_Stg_Branches_BatchStatus
        ON Stg.Stg_Branches  (ETL_BatchID, ETL_Status);

    CREATE INDEX IX_Stg_FactSales_OrderID
        ON Stg.Stg_FactSales (OrderID, OrderItemID);

    CREATE INDEX IX_Stg_FactSales_BatchStatus
        ON Stg.Stg_FactSales (ETL_BatchID, ETL_Status);

    COMMIT TRANSACTION T_Stg_IX;
    PRINT N'[OK] Staging indexes created successfully. / Index های Staging ایجاد شدند.';
END TRY
BEGIN CATCH
    IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION T_Stg_IX;
    PRINT N'[ERROR] Staging index creation failed: ' + ERROR_MESSAGE();
    THROW;
END CATCH
GO





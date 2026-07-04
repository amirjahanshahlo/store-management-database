/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 03_Constraints_Staging.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] Unique Constraint های لایه Staging - جلوگیری از بارگذاری مجدد
       همان رکورد در یک Batch (Idempotency در سطح کلید طبیعی).
  [EN] Unique constraints for the Staging layer - prevent the same
       record from being loaded twice within a batch (natural-key
       level idempotency).
================================================================================
*/


USE ShopDB;
GO


-- ============================================================
-- [FA] Unique Constraints برای جلوگیری از بارگذاری مجدد
-- [EN] Unique Constraints to prevent duplicate loads
-- ============================================================
ALTER TABLE Stg.Stg_Customers
    ADD CONSTRAINT UQ_Stg_Customers_ID  UNIQUE (CustomerID);

ALTER TABLE Stg.Stg_Products
    ADD CONSTRAINT UQ_Stg_Products_ID   UNIQUE (ProductID);

ALTER TABLE Stg.Stg_Orders
    ADD CONSTRAINT UQ_Stg_Orders_ID     UNIQUE (OrderID);

ALTER TABLE Stg.Stg_OrderItems
    ADD CONSTRAINT UQ_Stg_OrderItems_ID UNIQUE (OrderItemID);
GO

ALTER TABLE Stg.Stg_Branches
    ADD CONSTRAINT UQ_Stg_Branches_ID   UNIQUE (BranchID);
GO

-- [FA] Stg_FactSales کلید طبیعی ندارد (denormalized) - فقط ترکیب
--      OrderID + OrderItemID یکتاست
-- [EN] Stg_FactSales has no single natural key (denormalized) - only
--      the OrderID + OrderItemID combination is unique
ALTER TABLE Stg.Stg_FactSales
    ADD CONSTRAINT UQ_Stg_FactSales_OrderItem UNIQUE (OrderID, OrderItemID);
GO

PRINT N'[OK] Staging unique constraints applied. / Constraint های یکتایی Staging اعمال شدند.';
GO








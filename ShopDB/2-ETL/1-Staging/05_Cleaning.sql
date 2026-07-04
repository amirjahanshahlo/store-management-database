/*
================================================================================
  ShopDB | ETL Staging Layer | SQL Server 2019+
  File    : 04_Cleaning.sql
  Layer   : 2-ETL / 1-Staging
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] پاکسازی داده‌های خام Staging قبل از بارگذاری به Dwh:
       نرمال‌سازی شماره تلفن، حذف فاصله اضافی، تکمیل مقادیر NULL،
       و فیلتر تاریخ‌های نامعتبر (آینده).
       این اسکریپت باید بعد از 02-Procedures/ Load_STG* و قبل از
       2-Procedures (Stg -> Dwh) اجرا شود.
  [EN] Cleans raw Staging data before loading into Dwh:
       phone-number normalization, whitespace trimming, NULL backfill,
       and filtering invalid (future) dates.
       Must run after 02-Procedures / Load_STG* and before the
       2-Procedures (Stg -> Dwh) scripts.
================================================================================
*/


USE ShopDB;
GO

-- [FA] نرمال‌سازی شماره تلفن: حذف خط فاصله، فاصله، و پرانتز
-- [EN] Normalize phone numbers: remove dashes, spaces, parentheses
UPDATE Stg.Stg_Customers
SET PhoneNumber =
    REPLACE(
    REPLACE(
    REPLACE(PhoneNumber,'-',''),
    ' ',''),
    '(','');

-- [FA] نرمال‌سازی شماره تلفن: حذف خط فاصله، فاصله، و پرانتز
-- [EN] Normalize phone numbers: remove dashes, spaces, parentheses
UPDATE Stg.Stg_Customers
SET PhoneNumber = REPLACE(PhoneNumber,')','');



-- [FA] حذف فاصله اضافی از ابتدا/انتهای نام
-- [EN] Trim leading/trailing whitespace from names
UPDATE Stg.Stg_Customers
SET
    FirstName = UPPER(LTRIM(RTRIM(FirstName))),
    LastName  = UPPER(LTRIM(RTRIM(LastName)));



-- [FA] تکمیل شهر نامعلوم با مقدار پیش‌فرض
-- [EN] Backfill unknown city with a default value
UPDATE Stg.Stg_Customers
SET City = 'Unknown'
WHERE City IS NULL


-- [FA] مشتری بدون آدرس را غیرفعال علامت بزن (داده ناقص)
-- [EN] Flag customers without an address as inactive (incomplete data)
UPDATE Stg.Stg_Customers
SET IsActive = 0
WHERE City IS NULL


----------------------------------------------------

-- [FA] حذف تاریخ‌های نامعتبر (در آینده) - علامت‌گذاری برای بازبینی
-- [EN] Null-out invalid (future) dates - flagged for review
UPDATE Stg.Stg_FactSales
SET OrderDate = NULL
WHERE OrderDate > GETDATE();


-- [FA] تکمیل مقادیر مالی NULL با صفر تا محاسبات Fact خطا ندهند
-- [EN] Backfill NULL financial values with zero so Fact calculations don't fail
UPDATE Stg.Stg_FactSales
SET UnitPrice = 0
WHERE UnitPrice IS NULL

UPDATE Stg.Stg_FactSales
SET CostPrice = 0
WHERE CostPrice IS NULL

UPDATE Stg.Stg_FactSales
SET SalesAmount = 0
WHERE SalesAmount IS NULL

UPDATE Stg.Stg_FactSales
SET DiscountAmount = 0
WHERE DiscountAmount IS NULL

UPDATE Stg.Stg_FactSales
SET TaxAmount = 0
WHERE TaxAmount IS NULL

UPDATE Stg.Stg_FactSales
SET ShippingCost = 0
WHERE ShippingCost IS NULL

UPDATE Stg.Stg_FactSales
SET FinalAmount = 0
WHERE FinalAmount IS NULL


------------------------------------------------------

-- [FA] تکمیل مقادیر مالی NULL در آیتم‌های سفارش
-- [EN] Backfill NULL financial values in order items
UPDATE Stg.Stg_OrderItems
SET UnitPrice = 0
WHERE UnitPrice IS NULL

UPDATE Stg.Stg_OrderItems
SET CostPrice = 0
WHERE CostPrice IS NULL

UPDATE Stg.Stg_OrderItems
SET Discount = 0
WHERE Discount IS NULL

-----------------------------------------------


-- [FA] فیلتر تاریخ سفارش نامعتبر (آینده)
-- [EN] Filter invalid (future) order dates
UPDATE Stg.Stg_Orders
SET OrderDate = NULL
WHERE OrderDate > GETDATE();




------------------------------------------------------------

-- [FA] یکدست‌سازی نام محصول (حروف بزرگ + حذف فاصله اضافی)
-- [EN] Normalize product name (uppercase + trim whitespace)
UPDATE Stg.Stg_Products
SET
    ProductName = UPPER(LTRIM(RTRIM(ProductName)))




-- [FA] تکمیل موجودی NULL با صفر
-- [EN] Backfill NULL stock quantity with zero
UPDATE Stg.Stg_Products 
SET QuantityOnHand = 0 
WHERE QuantityOnHand IS NULL;

PRINT N'[OK] Staging data cleaned. / داده‌های Staging تمیز شدند.';
GO

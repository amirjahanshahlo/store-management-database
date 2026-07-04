/*
================================================================================
  ShopDB | OLTP Retail Database | SQL Server 2019+
  File    : 07_Functions.sql
  Layer   : 1-OLTP
  Version : 5.0
  Author  : Amir Jahanshahlou
  Date    : 2026
--------------------------------------------------------------------------------
  [FA] توابع کمکی (Scalar UDFs) برای استفاده مشترک در سراسر پروژه.
  [EN] Helper scalar user-defined functions shared across the project.
--------------------------------------------------------------------------------
  [FA] فهرست توابع:
  [EN] Function list:
    dbo.fn_CalculateAge        - [FA] محاسبه سن دقیق بر اساس تاریخ تولد       [EN] Exact age from birth date
    dbo.fn_FullCustomerName    - [FA] ترکیب نام و نام خانوادگی                [EN] Combine first/last name
    dbo.fn_FiscalYear          - [FA] سال مالی یک تاریخ                       [EN] Fiscal year of a date
    dbo.fn_NetSaleAmount       - [FA] مبلغ خالص فروش پس از تخفیف             [EN] Net sale amount after discount
    dbo.fn_ProfitMarginPercent - [FA] درصد حاشیه سود یک محصول                 [EN] Profit margin percentage
================================================================================
*/

USE ShopDB;
GO

-- ============================================================
-- FUNCTION 1: dbo.fn_CalculateAge
-- [FA] محاسبه سن دقیق بر اساس تاریخ تولد
--      تفاوت با DATEDIFF ساده: روز تولد هنوز نرسیده رو در نظر می‌گیرد
-- [EN] Calculate exact age from birth date.
--      Unlike plain DATEDIFF, correctly handles pre-birthday dates.
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_CalculateAge
(
    @BirthDate DATE
)
RETURNS INT
AS
BEGIN
    DECLARE @Age INT;

    -- [FA] اختلاف سال خام
    -- [EN] Raw year difference
    SET @Age = DATEDIFF(YEAR, @BirthDate, GETDATE());

    -- [FA] اگر روز تولد امسال هنوز نرسیده، یک سال کم کن
    -- [EN] If this year's birthday hasn't occurred yet, subtract 1
    IF DATEADD(YEAR, @Age, @BirthDate) > GETDATE()
        SET @Age = @Age - 1;

    RETURN @Age;
END;
GO


-- ============================================================
-- FUNCTION 2: dbo.fn_FullCustomerName
-- [FA] ترکیب نام و نام خانوادگی با trim خودکار
-- [EN] Combine first and last name with automatic trimming
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_FullCustomerName
(
    @FirstName  NVARCHAR(100),
    @LastName   NVARCHAR(100)
)
RETURNS NVARCHAR(201)
AS
BEGIN
    RETURN LTRIM(RTRIM(
        ISNULL(@FirstName, N'') + N' ' + ISNULL(@LastName, N'')
    ));
END;
GO


-- ============================================================
-- FUNCTION 3: dbo.fn_FiscalYear
-- [FA] استخراج سال مالی از یک تاریخ
--      در صورت نیاز می‌توان شروع سال مالی را تغییر داد
-- [EN] Extract fiscal year from a date.
--      Can be adjusted if fiscal year doesn't start in January.
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_FiscalYear
(
    @InputDate DATE
)
RETURNS INT
AS
BEGIN
    -- [FA] فرض: سال مالی با سال میلادی یکی است (ژانویه تا دسامبر)
    -- [EN] Assumption: fiscal year equals calendar year (Jan–Dec)
    RETURN YEAR(@InputDate);
END;
GO


-- ============================================================
-- FUNCTION 4: dbo.fn_NetSaleAmount
-- [FA] محاسبه مبلغ خالص فروش پس از اعمال تخفیف
-- [EN] Calculate net sale amount after applying discount
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_NetSaleAmount
(
    @Quantity        INT,
    @UnitPrice       DECIMAL(18, 2),
    @DiscountPercent DECIMAL(5, 2)
)
RETURNS DECIMAL(18, 2)
AS
BEGIN
    -- [FA] اگر درصد تخفیف NULL بود، صفر در نظر بگیر
    -- [EN] Treat NULL discount as 0%
    DECLARE @Discount DECIMAL(5, 2) = ISNULL(@DiscountPercent, 0);

    RETURN (@Quantity * @UnitPrice) * (1.0 - (@Discount / 100.0));
END;
GO


-- ============================================================
-- FUNCTION 5: dbo.fn_ProfitMarginPercent
-- [FA] محاسبه درصد حاشیه سود بر اساس قیمت فروش و قیمت تمام‌شده
-- [EN] Calculate profit margin percentage from sale and cost price
-- ============================================================
CREATE OR ALTER FUNCTION dbo.fn_ProfitMarginPercent
(
    @SalePrice  DECIMAL(18, 2),
    @CostPrice  DECIMAL(18, 2)
)
RETURNS DECIMAL(5, 2)
AS
BEGIN
    -- [FA] جلوگیری از تقسیم بر صفر
    -- [EN] Guard against division by zero
    IF @SalePrice IS NULL OR @SalePrice = 0
        RETURN 0;

    RETURN ROUND(
        ((@SalePrice - @CostPrice) * 100.0) / @SalePrice,
        2
    );
END;
GO

-- ============================================================
-- [FA] خلاصه
-- [EN] Summary
-- ============================================================
PRINT N'';
PRINT N'============================================================';
PRINT N'[SUCCESS] ShopDB v5.0 - All scalar functions created. / تمام توابع ایجاد شدند.';
PRINT N'  dbo.fn_CalculateAge';
PRINT N'  dbo.fn_FullCustomerName';
PRINT N'  dbo.fn_FiscalYear';
PRINT N'  dbo.fn_NetSaleAmount';
PRINT N'  dbo.fn_ProfitMarginPercent';
PRINT N'============================================================';
GO

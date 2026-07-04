# ShopDB | پروژه تحلیل داده فروشگاهی

<div dir="rtl">

پروژه کامل End-to-End در حوزه Data Engineering و Data Analysis: از دیتابیس عملیاتی (OLTP) تا انبار داده (Data Warehouse)، ETL، و گزارش‌های تحلیلی Power BI.

این پروژه به‌عنوان نمونه‌کار (Portfolio) برای موقعیت **Data Analyst / BI Analyst** طراحی شده است.

</div>

## English Summary

A complete end-to-end Data Engineering / Data Analysis project: from an operational (OLTP) database to a Data Warehouse, ETL pipeline, and Power BI analytical reports. Built as a portfolio project for **Data Analyst / BI Analyst** roles.

---

## ساختار پروژه | Project Structure

```
ShopDB/
├── 00_MASTER_EXECUTION_ORDER.sql   # ترتیب دقیق اجرای کل پروژه
├── 00_DROP_ALL.sql                 # ریست کامل برای اجرای مجدد از صفر
│
├── 1-OLTP/                         # دیتابیس عملیاتی (ShopDB)
│   ├── 01_Create_Database.sql
│   ├── 02_Tables.sql               # 23 جدول
│   ├── 03_Constraints.sql          # PK, FK, UQ, CK
│   ├── 04_Seed_Data.sql            # داده تمرینی واقع‌گرایانه (~900 INSERT)
│   ├── 05_Indexes.sql
│   ├── 06_Views.sql
│   ├── 07_Functions.sql
│   ├── 08_Procedures.sql
│   ├── 09_Triggers.sql
│   ├── 10_Metadata_Catalog.sql     # Data Dictionary (Schema: Meta)
│   ├── 11_Shipping_Procedures.sql
│   └── 12_User_Management.sql     # Role ها + Row-Level Security
│
├── 2-ETL/                          # خط لوله ETL
│   ├── 1-Staging/                 # جداول میانی (Schema: Stg, داخل ShopDB)
│   │   ├── 01_Create_Staging_Tables.sql
│   │   ├── 02_Index_Staging.sql
│   │   ├── 03_Constraints_Staging.sql
│   │   ├── 04_Cleaning.sql
│   │   ├── 05_Duplicate_Handling.sql
│   │   └── 06_DataQualityLog.sql  # چارچوب کیفیت داده
│   ├── 2-Procedures/
│   │   ├── 01_Load_Oltp_to_Stg.sql
│   │   ├── 02_Load_Stg_to_Dwh_Dimensions.sql   # SCD Type 2 کامل
│   │   └── 03_Load_Stg_to_Dwh_Facts.sql
│   ├── 3-Orchestration/
│   │   ├── 01_Run_Full_ETL.sql
│   │   └── 02_Agent_Job_Setup.sql  # زمان‌بندی شبانه خودکار
│   └── 4-Files/
│       ├── config.yaml
│       └── etl_csv_loader.py       # بارگذاری اختیاری از CSV
│
├── 3-DWH/                          # انبار داده (ShopDW) — Star Schema
│   ├── 01_Create_Database.sql
│   ├── 02_Dimensions.sql           # DimCustomer, DimProduct, DimBranch, DimDate
│   ├── 03_Facts.sql                # FactSales, FactReturns
│   ├── 04_Populate_DimDate.sql     # بدون نیاز به CSV خارجی (CTE بازگشتی)
│   ├── 05_Indexes.sql
│   ├── 06_Views.sql                # Schema: Analytics
│   ├── 07_Validation.sql
│   ├── 08_Audit_Log.sql
│   ├── 09_Data_Marts.sql           # SalesMart, CustomerMart, InventoryMart
│   └── StarSchema_Diagram.png
│
├── 4-Analytics/                    # کوئری‌های تحلیلی پیشرفته
│   ├── 1-Core/                     # فروش، مشتری، محصول، شعبه، زمان
│   ├── 2-KPI/                      # داشبورد KPI، Business Insights، Executive Summary
│   ├── 3-Customer/                 # RFM, Cohort, Churn, Retention, CLV
│   ├── 4-Advanced/                 # Basket Analysis, Pareto, Funnel
│   └── 5-Views/                    # View های آماده Power BI
│
├── 5-PowerBI/
│   └── ShopDB_Dashboard.pbix
│
└── 6-Docs/
    ├── 01_File_Documentation.docx
    ├── 02_Chapter_Summary.docx
    └── 03_Project_Overview.docx
```

---

## معماری | Architecture

<div dir="rtl">

```
   فایل CSV (اختیاری)
        │
        ▼
┌─────────────┐     ┌──────────────┐     ┌──────────────┐     ┌────────────┐
│ ShopDB OLTP │ ──► │ ShopDB.Stg.* │ ──► │ ShopDW.Dwh.* │ ──► │  Power BI  │
│  (تراکنشی)  │     │  (میانی)     │     │ (Star Schema)│     │            │
└─────────────┘     └──────────────┘     └──────────────┘     └────────────┘
```

دو دیتابیس مستقل روی یک سرور: **ShopDB** (عملیاتی) و **ShopDW** (انبار داده). ETL از طریق Cross-Database Query بین این دو ارتباط برقرار می‌کند.

</div>

---

## نحوه اجرا | How to Run

<div dir="rtl">

1. فایل `00_MASTER_EXECUTION_ORDER.sql` را باز کنید — این فایل ترتیب دقیق اجرای همه اسکریپت‌ها را نشان می‌دهد (خودش اجرا نمی‌شود، فقط راهنماست).
2. هر فایل SQL را به همان ترتیب در SSMS یا Azure Data Studio اجرا کنید.
3. برای اجرای کامل ETL پس از ساخت جداول: `2-ETL/3-Orchestration/01_Run_Full_ETL.sql`
4. برای اعتبارسنجی: `3-DWH/07_Validation.sql`
5. برای ریست کامل پروژه: `00_DROP_ALL.sql`

**پیش‌نیازها:** SQL Server 2019 یا بالاتر، دسترسی sysadmin (برای 12_User_Management.sql و Agent Job، اختیاری).

</div>

```
-- Quick start (after running all setup files):
EXEC ShopDB.Stg.usp_LoadAllStaging;
EXEC ShopDW.Dwh.usp_LoadAllDimensions;
EXEC ShopDW.Dwh.usp_LoadAllFacts;
EXEC ShopDW.mart.usp_LoadAllMarts;
```

---

## ویژگی‌های کلیدی | Key Features

| ویژگی | توضیح |
|---|---|
| **Re-runnable from scratch** | `00_DROP_ALL.sql` + اجرای مجدد ترتیبی = بازسازی کامل بدون فایل اضافه |
| **Transactions** | تمام DDL/DML های گروهی در `BEGIN TRANSACTION ... TRY/CATCH` |
| **Bilingual comments** | هر بخش کد دارای کامنت فارسی `[FA]` و انگلیسی `[EN]` |
| **Consistent naming** | PascalCase برای جدول/ستون، `usp_` برای Procedure، `fn_` برای Function، `IX_`/`UQ_`/`FK_`/`PK_` برای Constraint |
| **SCD Type 2** | تمام Dimension ها تاریخچه تغییرات را با `StartDate/EndDate/IsCurrent` نگه می‌دارند |
| **Data Quality Framework** | `Stg.usp_DataQualityCheck` ۷ قانون کیفیت داده را بررسی و لاگ می‌کند |
| **Row-Level Security** | نمونه آماده در `Security.BranchAccessPolicy` |
| **No external CSV dependency** | `DimDate` با CTE بازگشتی T-SQL پر می‌شود |

---

## فصل‌های پروژه | Project Chapters

<div dir="rtl">

| فصل | محتوا |
|---|---|
| **فصل ۱ - OLTP** | طراحی و ساخت دیتابیس عملیاتی با ۱۰ Schema، ۲۳ جدول، Index، View، Function، Procedure، Trigger |
| **فصل ۲ - ETL** | لایه Staging، پاکسازی داده، رفع تکراری، چارچوب کیفیت داده، بارگذاری Dimension/Fact با SCD Type 2، Orchestration |
| **فصل ۳ - DWH** | Star Schema با ۲ Fact و ۴ Dimension، Data Mart، Audit Log، اعتبارسنجی |
| **فصل ۴ - Analytics** | بیش از ۲۰ فایل کوئری تحلیلی: RFM, Cohort, Churn, Retention, CLV, Pareto, Basket Analysis, Funnel |
| **فصل ۵ - Power BI** | داشبورد تعاملی روی Star Schema |

جزئیات کامل هر فصل و توضیح خط‌به‌خط فایل‌ها در پوشه `6-Docs` موجود است.

</div>

---

## نکات فنی مهم | Important Technical Notes

<div dir="rtl">

- **دو دیتابیس مستقل:** `ShopDB` (OLTP) و `ShopDW` (DWH) روی یک سرور. ETL با Cross-Database Query (`ShopDB.Stg.X`) کار می‌کند.
- **کلید Surrogate:** تمام Dimension ها `*Key` (مثل `CustomerKey`) به‌عنوان Surrogate Key دارند؛ `CustomerID` کلید طبیعی از OLTP است.
- **محاسبه سود:** ستون `ProfitAmount` در `FactSales` یک Computed Column (`PERSISTED`) است.
- **امنیت:** رمزهای عبور نمونه در `12_User_Management.sql` فقط برای محیط تمرینی هستند؛ در Production حتماً تغییر دهید.

</div>

---

## Author

**Amir Jahanshahlou**
Data Analyst — Portfolio Project — 2026 (1405)

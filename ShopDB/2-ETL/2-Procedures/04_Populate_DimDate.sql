



USE ShopDW


EXEC sp_configure 'show advanced options', 1;
RECONFIGURE;

EXEC sp_configure 'Ad Hoc Distributed Queries', 1;
RECONFIGURE;






BULK INSERT Dwh.DimDate
FROM 'C:\Users\Asus\Desktop\ShopDB\Files\Csv\DimDate.CSV'
WITH (
    FIRSTROW = 2,
    FIELDTERMINATOR = ',',
    ROWTERMINATOR = '0x0A',
    CODEPAGE = '65001'
);













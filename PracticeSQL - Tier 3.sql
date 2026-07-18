USE AdventureWorksDW2025
--Tier 3

--In DimProduct_Practice, apply a 10% price increase (ListPrice) to every product in the "Road Bikes"
--subcategory. (JOIN to DimProductSubcategory to find the right rows.)
CREATE TABLE dbo.ProductPriceLog (
    ProductKey    INT,
    OldListPrice  MONEY,
    NewListPrice  MONEY,
    ChangedDate   DATETIME DEFAULT GETDATE()
);

Update dpp
SET dpp.ListPrice = dpp.ListPrice * 1.10
OUTPUT deleted.ProductKey, deleted.ListPrice, inserted.ListPrice 
INTO dbo.ProductPriceLog(ProductKey, OldListPrice, NewListPrice)
FROM DimProduct_Practice AS dpp
INNER JOIN DimProductSubcategory AS dps
ON dpp.ProductSubcategoryKey = dps.ProductSubcategoryKey
WHERE dps.EnglishProductSubcategoryName = 'Road Bikes';

SELECT * FROM dbo.ProductPriceLog;

--In FactInternetSales_Practice, delete all rows where the
--related product's DiscontinuedDate is not null (i.e. remove
--sales for discontinued products). Write the SELECT first to
--confirm the row count before running the DELETE.
SELECT fis_p.ProductKey, dpp.EnglishProductName, dpp.EndDate
FROM FactInternetSales_Practice AS fis_p
INNER JOIN DimProduct_Practice AS dpp
ON fis_p.ProductKey = dpp.ProductKey
WHERE dpp.EndDate IS NOT NULL


DELETE fis_p
FROM FactInternetSales_Practice AS fis_p
INNER JOIN DimProduct_Practice AS dpp
ON fis_p.ProductKey = dpp.ProductKey
WHERE dpp.EndDate IS NOT NULL;

--Update FactInternetSales_Practice to flag (add a bit
--column first) any order where SalesAmount is more than
--double the product's ListPrice at time of sale — a "possible
--pricing error" flag.

ALTER TABLE FactInternetSales_Practice
ADD PricingErrorFlg BIT NOT NULL DEFAULT 0;

UPDATE fis_p
SET fis_p.PricingErrorFlg = 1
FROM FactInternetSales_Practice AS fis_p
INNER JOIN DimProduct_Practice AS dpp
ON fis_p.ProductKey = dpp.ProductKey
WHERE fis_p.SalesAmount > dpp.ListPrice * 2
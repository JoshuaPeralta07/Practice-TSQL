USE AdventureWorksDW2025;

--Round 2
--Tier 3

--Wrap an UPDATE (5% price increase on one subcategory)
--and a corresponding INSERT into a log table inside an
--explicit BEGIN TRANSACTION / COMMIT — with a TRY/CATCH
--block that rolls back and reports the error if anything fails.

CREATE TABLE PriceUpdatesLogs(
	UpdateID INT IDENTITY (1,1) PRIMARY KEY,
	UpdatedBy VARCHAR(50),
	UpdateDescription VARCHAR(50),
	DateOfUpdate DATETIME
);


BEGIN TRY
	BEGIN TRANSACTION;

		--Update ListPrice with 5% increase in one subcategory.
		UPDATE dpp
		SET dpp.ListPrice = dpp.ListPrice * 1.05
		FROM DimProduct_Practice AS dpp
		INNER JOIN DimProductSubcategory AS dps
		ON dpp.ProductSubcategoryKey = dps.ProductSubcategoryKey
		WHERE dps.EnglishProductSubcategoryName = 'Road Bikes';

		--Insert update logs to PriceUpdateLogs
		INSERT INTO PriceUpdatesLogs (UpdatedBy, UpdateDescription, DateOfUpdate)
		VALUES(SYSTEM_USER, 'Update ListPrice in DimProduct_Practice by 5% for subcategory Road Bikes',
		GETDATE());

		COMMIT TRANSACTION;
END TRY
BEGIN CATCH

	--Rollback if failed
	ROLLBACK TRANSACTION;
	SELECT ERROR_NUMBER() AS ErrorNumber, ERROR_MESSAGE() AS ErrorMessage;

END CATCH


--Add a PriceTier column to DimProduct_Practice and
--populate it using a CASE expression: 'Low' if ListPrice < 
--50, 'Medium' if between 50 and 500, 'High' otherwise.

ALTER TABLE DimProduct_Practice
ADD PriceTier VARCHAR(20);

UPDATE DimProduct_Practice
SET PriceTier = CASE
	WHEN ListPrice < 50 THEN 'Low'
	WHEN ListPrice <=500 THEN 'Medium'
	WHEN ListPrice IS NULL THEN 'Unknown'
	ELSE 'High'
END


--Create a dbo.HighValueSales_Archive table with the same
--structure as FactInternetSales_Practice (hint: SELECT * 
--INTO ... WHERE 1=0 is a fast way to copy a table's structure with zero rows).
--Using a CTE, move every row with SalesAmount > 1000 into it.

SELECT * INTO dbo.HighValueSales_Archive 
FROM dbo.FactInternetSales_Practice
WHERE 1=0;

WITH HighValueSales
AS (
	SELECT * FROM FactInternetSales_Practice
	WHERE SalesAmount > 1000
)

INSERT INTO dbo.HighValueSales_Archive
SELECT * FROM HighValueSales;

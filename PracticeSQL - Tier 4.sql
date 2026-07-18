USE AdventureWorksDW2025

--Create a dbo.ProductPriceHistory table (ProductKey,
--ListPrice, EffectiveDate, EndDate, IsCurrent) and
--populate it from DimProduct_Practice — this is a Type 2
--SCD structure. Insert current prices with 
--EffectiveDate = GETDATE(), EndDate = NULL, IsCurrent = 1.
CREATE TABLE ProductPriceHistory(
	ProductKey INT,
	ListPrice MONEY,
	EffectiveDate DATETIME,
	EndDate DATETIME,
	IsCurrent BIT
);

INSERT INTO ProductPriceHistory(ProductKey, ListPrice, EffectiveDate, EndDate, IsCurrent)
SELECT ProductKey, ListPrice, GETDATE(), NULL, 1
FROM DimProduct_Practice;

SELECT * FROM dbo.ProductPriceHistory

--Create a dbo.sourceProductPrices staging table
--(ProductKey, NewListPrice). Insert a few rows: one product
--with a changed price, one brand-new ProductKey not in
--DimProduct_Practice at all.

CREATE TABLE sourceProductPrices(
	ProductKey INT,
	NewListPrice MONEY
);

INSERT INTO sourceProductPrices (ProductKey, NewListPrice)
VALUES
	(1, 699.99),
	(2, 324.99),
	(3, 589.00),
	(607, 999.99);

SELECT * FROM sourceProductPrices

--Write a stored procedure usp_ApplyPriceChanges that:
--For products in the source with a different price than current: 
--expire the old ProductPriceHistory row (EndDate = GETDATE(), IsCurrent = 0) and insert a
--new current row with the new price.
--For products in the source not yet in ProductPriceHistory at all: insert a new current row.
--Use MERGE where you can, and think through why a
--straight MERGE alone can't fully do the SCD2 "expire
--old row" logic in one clean statement (this is a great thing to be able to explain out loud).

CREATE PROCEDURE usp_ApplyPriceChanges
AS
BEGIN
	SET NOCOUNT ON;

	UPDATE price_history
	SET EndDate = GETDATE(), IsCurrent = 0
	FROM dbo.ProductPriceHistory AS price_history
	INNER JOIN dbo.sourceProductPrices AS source_prices
	ON price_history.ProductKey = source_prices.ProductKey
	WHERE price_history.IsCurrent = 1 AND price_history.ListPrice <> source_prices.NewListPrice;

	INSERT INTO 
	dbo.ProductPriceHistory(ProductKey, ListPrice, EffectiveDate, EndDate, IsCurrent)
	SELECT source_price.ProductKey, source_price.NewListPrice, GETDATE(), NULL, 1
	FROM dbo.sourceProductPrices AS source_price
	LEFT JOIN dbo.ProductPriceHistory AS price_history
	ON source_price.ProductKey = price_history.ProductKey
	AND price_history.IsCurrent = 1
	WHERE price_history.ProductKey IS NULL
	OR price_history.ListPrice <> source_price.NewListPrice;

END;

EXEC usp_ApplyPriceChanges

SELECT * FROM ProductPriceHistory
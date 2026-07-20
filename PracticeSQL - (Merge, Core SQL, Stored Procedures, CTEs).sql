USE AdventureWorksDW2025;
GO

SELECT * FROM FactInternetSales
--ROUND 4

--(Core SQL) Return each customer's 
--total sales and order count, but only 
--for customers with more than 5 distinct orders.

SELECT dc.CustomerKey,
dc.FirstName + ' ' + dc.LastName AS Customer_Name,
SUM(fis.SalesAmount) AS Total_Sales,
COUNT(DISTINCT fis.SalesOrderNumber) AS Order_Count
FROM FactInternetSales AS fis
INNER JOIN DimCustomer AS dc
ON fis.CustomerKey = dc.CustomerKey
GROUP BY dc.CustomerKey, dc.FirstName, dc.LastName
HAVING COUNT(DISTINCT fis.SalesOrderNumber) > 5
ORDER BY Total_Sales DESC;
GO


--(MERGE) Create two small generic tables — dbo.Departments_Practice (DeptID, DeptName) and
--dbo.sourceDepartments (same columns) — with a few overlapping and new rows. 
--Write a MERGE that upserts source into target.

CREATE TABLE dbo.Departments_Practice(
	DeptID INT PRIMARY KEY,
	DeptName NVARCHAR(50)
);
GO

CREATE TABLE dbo.sourceDepartments(
	DeptID INT,
	DeptName NVARCHAR(50)
);
GO

MERGE INTO Departments_Practice AS target
USING sourceDepartments AS source
ON target.DeptID = source.DeptID
WHEN MATCHED AND (target.DeptName <> source.DeptName) THEN
	UPDATE SET target.DeptName = source.DeptName
WHEN NOT MATCHED THEN
	INSERT (DeptID, DeptName)
	VALUES (source.DeptID, source.DeptName);

GO

--(Stored Procedure) Wrap a single-department version of #2 into usp_SyncDepartment, 
--taking @DeptID and @DeptName as parameters, merging just that one row.

CREATE PROCEDURE usp_SyncDepartment
	@DeptID INT,
	@DeptName NVARCHAR(50)

AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		MERGE INTO Departments_Practice AS target
		USING (
			SELECT @DeptID AS DeptID, @DeptName AS DeptName
		) AS source
		ON target.DeptID = source.DeptID

		WHEN MATCHED AND (target.DeptName <> source.DeptName) THEN
			UPDATE SET target.DeptName = source.DeptName

		WHEN NOT MATCHED THEN
			INSERT (DeptID, DeptName)
			VALUES (source.DeptID, source.DeptName);

		COMMIT TRANSACTION;
	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH

END;
GO

EXEC usp_SyncDepartment @DeptID = 8, @DeptName = 'Partners';
GO

--(Core SQL / CTE) Using a CTE, find the second-highest-selling product overall 
--(by total SalesAmount), across all categories — not per category this time.

WITH SecondHighestSellingProduct AS (
	SELECT dpc.EnglishProductCategoryName AS CategoryName,
		dp.EnglishProductName AS ProductName,
		SUM(fis.SalesAmount) AS TotalSalesAmount,
		ROW_NUMBER() OVER (ORDER BY SUM(fis.SalesAmount) DESC) AS Rank_Number
		FROM FactInternetSales AS fis
		INNER JOIN DimProduct AS dp
		ON fis.ProductKey = dp.ProductKey
		INNER JOIN DimProductSubcategory AS dps
		ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
		INNER JOIN DimProductCategory AS dpc
		ON dps.ProductCategoryKey = dpc.ProductCategoryKey
		GROUP BY dpc.EnglishProductCategoryName, dp.EnglishProductName
)
SELECT CategoryName, ProductName, TotalSalesAmount
FROM SecondHighestSellingProduct
WHERE Rank_Number = 2
GO

--(MERGE) Add an IsDeleted bit column to sourceDepartments. 
--Write a MERGE where: if a matched source row has IsDeleted = 1, 
--the target row gets deleted; otherwise a matched row gets updated normally; 
--unmatched source rows get inserted. 
--(Hint: MERGE allows two WHEN MATCHED clauses — one with an extra AND condition, 
--one without — as long as one does DELETE and the other does UPDATE.)



MERGE INTO Departments_Practice AS target
USING sourceDepartments AS source
ON target.DeptID = source.DeptID

WHEN MATCHED AND source.IsDeleted = 1 THEN
	DELETE

WHEN MATCHED THEN
	UPDATE SET target.DeptName = source.DeptName

WHEN NOT MATCHED THEN
	INSERT (DeptId, DeptName)
	VALUES (source.DeptId, source.DeptName);

SELECT * FROM Departments_Practice;
GO

--(Core SQL) Find all customers whose total spend is 
--above the average total spend across all customers. 
--(Hint: you'll need a subquery or CTE to compute the average first.)

WITH TotalSpend AS (
	SELECT dc.CustomerKey AS CustomerKey,SUM(fis.SalesAmount) AS TotalSales
	FROM FactInternetSales AS fis
	INNER JOIN DimCustomer AS dc
	ON fis.CustomerKey = dc.CustomerKey
	GROUP BY dc.CustomerKey
)
SELECT CustomerKey, TotalSales
FROM TotalSpend
WHERE TotalSales > (SELECT AVG(TotalSales) FROM TotalSpend)
ORDER BY TotalSales DESC;
GO


--(Stored Procedure) Write usp_TerritoriesAboveThreshold that 
--takes a single parameter @MinSales and returns every
--sales territory whose total internet sales exceed that value — 
--a parameterized version of an earlier fixed-threshold query.

CREATE PROCEDURE usp_TerritoryAboveThreshold
	@MinSales MONEY

AS 
BEGIN
	SET NOCOUNT ON;


	SELECT dst.SalesTerritoryRegion AS Region,
			dst.SalesTerritoryCountry AS Country,
			SUM(fis.SalesAmount) AS TotalSales
			FROM FactInternetSales AS fis
			INNER JOIN DimSalesTerritory AS dst
			ON fis.SalesTerritoryKey = dst.SalesTerritoryKey
			GROUP BY dst.SalesTerritoryRegion, dst.SalesTerritoryCountry
			HAVING SUM(fis.SalesAmount) > @MinSales
			

END

EXEC usp_TerritoryAboveThreshold @MinSales = 500000;
GO

--(MERGE) Build a staging table sourceProductDetails with more columns than your target needs (e.g., include
--ListPrice, Color, Weight, plus one irrelevant column like LastSyncedBy). Write a MERGE that only updates ListPrice
--and Color on the target — ignoring the other staging columns entirely.

CREATE TABLE sourceProductDetails(
	ProductKey INT,
	ListPrice MONEY,
	Color NVARCHAR(15),
	Weight FLOAT,
	LastSyncedBy DATETIME
);
GO

INSERT INTO sourceProductdetails (ProductKey, ListPrice, Color, Weight, LastSyncedBY)
VALUES (212, 34.99, 'Yellow', 2.5, GETDATE()), (213, 44.99, 'Indigo', 2.5, GETDATE()), (214, 54.74, 'Orange', 2.5, GETDATE())
GO

MERGE INTO DimProduct_Practice AS target
USING sourceProductDetails AS source
ON target.ProductKey = source.ProductKey

WHEN MATCHED AND (target.ListPrice <> source.ListPrice OR target.Color <> source.Color) THEN
	UPDATE SET target.ListPrice = source.ListPrice, target.Color = source.Color;

GO


--(Core SQL) Increase ListPrice by 10% for every product in the "Mountain Bikes" subcategory 
--— but this time using a subquery in the WHERE clause instead of a JOIN, as an alternate 
--technique to the UPDATE-via-JOIN pattern you've already practiced.

UPDATE dpp
SET dpp.ListPrice = dpp.ListPrice * 1.10
FROM DimProduct_Practice AS dpp
WHERE dpp.ProductSubcategoryKey IN (
	SELECT ProductSubcategoryKey
	FROM DimProductSubcategory
	WHERE EnglishProductSubcategoryName = 'Mountain Bikes'
)
GO

--(Stored Procedure) Write usp_SalesByCategoryYear_Safe — a version of your earlier category/year procedure 
--that first checks whether @CategoryName actually exists in DimProductCategory, 
--and raises a clear custom error if it doesn't, instead of silently returning zero rows.

CREATE PROCEDURE usp_SalesByCategoryYear_Safe
	@CategoryName NVARCHAR(50)

AS
BEGIN
	SET NOCOUNT ON;

	IF NOT EXISTS (
		SELECT 1
		FROM DimProductCategory
		WHERE EnglishProductCategoryName = @CategoryName
	)
	BEGIN;
		THROW 50001, 'Category does not exists', 1;
	END;

	SELECT dpc.EnglishProductCategoryName AS CategoryName,
		dd.CalendarYear, SUM(fis.SalesAmount) AS TotalSales
		FROM FactInternetSales AS fis
		INNER JOIN DimDate AS dd
		ON fis.OrderDateKey = dd.DateKey
		INNER JOIN DimProduct AS dp
		ON fis.ProductKey = dp.ProductKey
		INNER JOIN DimProductSubcategory dps
		ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
		INNER JOIN DimProductCategory AS dpc
		ON dps.ProductCategoryKey = dpc.ProductCategoryKey
		WHERE dpc.EnglishProductCategoryName = @CategoryName
		GROUP BY dpc.EnglishProductCategoryName, dd.CalendarYear
		ORDER BY dd.CalendarYear

END;

EXEC usp_SalesByCategoryYear_Safe @CategoryName = 'Bikes';
GO

--(MERGE + Stored Procedure, full combined exercise) 
--This one mirrors Callum's actual Pets/sourcePets task most closely — 
--different table, same shape:
--Create dbo.Books (BookID auto-increment PK, Title, Author, Price) and insert 5 books.
--Create dbo.sourceBooks (BookID — not a PK, not auto-increment — Title, Author, Price).
--Copy one existing book into sourceBooks, then change its Price. Add one new book with BookID = NULL.
--Write a stored procedure usp_MergeBooks with a MERGE that updates the changed price and inserts the new book.
--Run it and validate the result.

CREATE TABLE Books (
	BookID INT IDENTITY(1,1) PRIMARY KEY,
	Title NVARCHAR(50),
	Author NVARCHAR(50),
	Price MONEY
);


INSERT INTO Books (Title, Author, Price)
VALUES ('Bleach', 'Tite Kubo', 24.99), ('Naruto', 'Masashi Kishimoto', 21.99), ('Harry Potter', 'J.K Rowling', 49.99), 
('Jujutsu Kaisen', 'Gege Akutami', 34.99), ('Chef Life', 'Anthony Bourdain', 69.99);

SELECT * FROM Books;

CREATE TABLE sourceBooks (
	BookID INT,
	Title NVARCHAR(50),
	Author NVARCHAR(50),
	Price MONEY
);


INSERT INTO sourceBooks (BookId, Title, Author, Price)
VALUES (1, 'Bleach', 'Tite Kubo', 34.99), (NULL, 'Percy Jackson', 'Rick Riordan', 44.99);

SELECT * FROM sourceBooks;

GO

CREATE PROCEDURE usp_MergeBooks
AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		MERGE INTO Books AS target
		USING sourceBooks AS source
		ON target.BookID = source.BookID

		WHEN MATCHED AND (target.Title <> source.Title OR target.Author <> source.Author OR target.Price <> source.Price) THEN
			UPDATE SET target.Title = source.Title,
						target.Author = source.Author,
						target.Price = source.Price

		WHEN NOT MATCHED THEN
			INSERT (Title, Author, Price)
			VALUES (source.Title, source.Author, source.Price);

		COMMIT TRANSACTION;
	
	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH
END

EXEC usp_MergeBooks;
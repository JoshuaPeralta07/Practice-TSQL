USE AdventureWorksDW2025;
--Round 2
--Tier 4

--Create a stored procedure usp_SalesByCategoryYear that
--takes @CategoryName as a parameter and returns total sales
--by year for just that category.

CREATE PROCEDURE usp_SalesByCategoryYear
	@CategoryName NVARCHAR(50)
AS
BEGIN
	SET NOCOUNT ON;

	SELECT dpc.EnglishProductCategoryName AS Category,
	dd.CalendarYear, SUM(fis.SalesAmount) AS TotalSales
	FROM FactInternetSales AS fis
	INNER JOIN DimDate AS dd
	ON fis.OrderDateKey = dd.DateKey
	INNER JOIN DimProduct AS dp
	ON fis.ProductKey = dp.ProductKey
	INNER JOIN DimProductSubcategory AS dps
	ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
	INNER JOIN DimProductCategory AS dpc
	ON dps.ProductCategoryKey = dpc.ProductCategoryKey
	WHERE dpc.EnglishProductCategoryName = @CategoryName
	GROUP BY dpc.EnglishProductCategoryName, dd.CalendarYear
	ORDER BY dd.CalendarYear

END;


EXEC usp_SalesByCategoryYear @CategoryName = 'Bikes';

--Create a stored procedure usp_UpdateProductPrice that
--takes @ProductKey and @NewPrice, and applies the SCD
--Type 2 pattern (expire old current row if the price actually
--differs, insert new current row) for just that one product —
--wrapped in an explicit transaction.

CREATE PROCEDURE dbo.usp_UpdateProductPrice
    @ProductKey INT,
    @NewPrice   MONEY
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- expire the current row, only if the price actually changed
        UPDATE dbo.ProductPriceHistory
        SET EndDate = GETDATE(), IsCurrent = 0
        WHERE ProductKey = @ProductKey
          AND IsCurrent = 1
          AND ListPrice <> @NewPrice;

        -- insert a new current row, only if a change (or a first-time entry) actually happened
        INSERT INTO dbo.ProductPriceHistory (ProductKey, ListPrice, EffectiveDate, EndDate, IsCurrent)
        SELECT @ProductKey, @NewPrice, GETDATE(), NULL, 1
        WHERE NOT EXISTS (
            SELECT 1 FROM dbo.ProductPriceHistory
            WHERE ProductKey = @ProductKey AND IsCurrent = 1
        );

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH;
END;


EXEC dbo.usp_UpdateProductPrice @ProductKey = 606, @NewPrice = 649.99;

--Turn your recursive employee hierarchy query (#6) into a
--stored procedure usp_GetEmployeeHierarchy that accepts
--@EmployeeKey as a parameter.

CREATE PROCEDURE usp_GetEmployeeHierarchy
    @EmployeeKey INT

AS
BEGIN
    SET NOCOUNT ON;


        WITH EmployeeHeirarchy AS
        (
	        SELECT EmployeeKey, FirstName + ' ' + LastName AS EmployeeName, ParentEmployeeKey,
	        0 AS HeirarchyLevel
	        FROM DimEmployee
            WHERE EmployeeKey = @EmployeeKey

	        UNION ALL

	        SELECT
                e.EmployeeKey,
                e.FirstName+ ' ' +e.LastName,
                e.ParentEmployeeKey,
                h.HeirarchyLevel + 1
            FROM DimEmployee AS e
            INNER JOIN EmployeeHeirarchy AS h
            ON e.ParentEmployeeKey = h.EmployeeKey
        )
        SELECT EmployeeKey, EmployeeName, HeirarchyLevel
        FROM EmployeeHeirarchy
        ORDER BY HeirarchyLevel

END;


EXEC usp_GetEmployeeHierarchy @EmployeeKey = 112


--Build a small "mini warehouse" table: create dbo.MonthlySalesSummary (year, month, category, total sales)
--and a stored procedure usp_RefreshMonthlySalesSummary that truncates and fully repopulates it from
--FactInternetSales, aggregated by year/month/category. (No need to actually schedule it — but be ready to explain in the
--nterview how you'd automate a nightly refresh: a SQL Server Agent Job calling EXEC usp_RefreshMonthlySalesSummary on
--a schedule.)



CREATE PROCEDURE usp_RefreshMonthlySalesSummary
AS
BEGIN
    SET NOCOUNT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        TRUNCATE TABLE dbo.MonthlySalesSummary;

        INSERT INTO dbo.MonthlySalesSummary(CalendarYear, CalendarMonth, TotalSales, ProductCategory)
        SELECT dd.CalendarYear, dd.EnglishMonthName, SUM(fis.SalesAmount), dpc.EnglishProductCategoryName
        FROM FactInternetSales AS fis
        INNER JOIN DimDate AS dd
        ON fis.OrderDateKey = dd.DateKey
        INNER JOIN DimProduct as dp
        ON fis.ProductKey = dp.ProductKey
        INNER JOIN DimProductSubcategory AS dps
        ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
        INNER JOIN DimProductCategory AS dpc
        ON dps.ProductCategoryKey = dpc.ProductCategoryKey
        GROUP BY dd.CalendarYear, dd.EnglishMonthName, dpc.EnglishProductCategoryName

        COMMIT TRANSACTION;

    END TRY
    BEGIN CATCH
        ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END;
GO

EXEC usp_RefreshMonthlySalesSummary;
SELECT * FROM dbo.MonthlySalesSummary;
USE AdventureWorksDW2025
--Tier 2

--Using a CTE, find the top 3 selling products (by total SalesAmount) 
--within each product category. 
--(Hint: window function ROW_NUMBER() OVER (PARTITION BY ... ORDER BY ...) 
--inside the CTE.)

WITH Top3Product AS (
	SELECT dpc.EnglishProductCategoryName,
	dp.EnglishProductName,
	SUM(fis.SalesAmount) AS TotalSalesAmount,
	ROW_NUMBER() 
	OVER (PARTITION BY dpc.EnglishProductCategoryName ORDER BY SUM(fis.SalesAmount) DESC) AS RankInCategory
	FROM FactInternetSales AS fis
	JOIN DimProduct AS dp
	ON fis.ProductKey = dp.ProductKey
	JOIN DimProductSubcategory AS dps
	ON dp.ProductSubcategoryKey = dps.ProductSubcategoryKey
	JOIN DimProductCategory dpc
	ON dps.ProductCategoryKey = dpc.ProductCategoryKey
	GROUP BY dpc.EnglishProductCategoryName, dp.EnglishProductName
)
SELECT EnglishProductCategoryName, EnglishProductName, TotalSalesAmount, RankInCategory
FROM Top3Product
WHERE RankInCategory <= 3
ORDER BY EnglishProductCategoryName, RankInCategory;

--Return year-over-year internet sales growth (total sales per year, plus a column showing the % change vs the previous year).
WITH YearSales AS (
	SELECT dd.CalendarYear AS CalendarYear, SUM(fis.SalesAmount) AS TotalSales
	FROM FactInternetSales AS fis
	JOIN DimDate AS dd
	ON fis.OrderDateKey = dd.DateKey
	GROUP BY dd.CalendarYear
),
SalesGrowth AS (
	SELECT CalendarYear, TotalSales,
	LAG(TotalSales) OVER(ORDER BY CalendarYear ASC) AS PreviousYearSales
	FROM YearSales
)
SELECT CalendarYear, TotalSales,
PreviousYearSales,
((TotalSales - PreviousYearSales) / PreviousYearSales) * 100 AS GrowthPercentage
FROM SalesGrowth
ORDER BY CalendarYear;

--Find customers who have purchased from more than one product category.
SELECT customer.CustomerKey,
customer.FirstName + ' ' + customer.LastName AS CustomerName,
COUNT(DISTINCT dpc.ProductCategoryKey) AS CategoriesPurchased
FROM FactInternetSales AS fis
INNER JOIN DimCustomer AS customer
ON fis.CustomerKey = customer.CustomerKey
INNER JOIN DimProduct AS dp
ON fis.ProductKey = dp.ProductKey
INNER JOIN DimProductSubCategory AS dps
ON dp.ProductSubcategoryKey = dps.ProductSubCategoryKey
INNER JOIN DimProductCategory as dpc
ON dps.ProductCategoryKey = dpc.ProductCategoryKey
GROUP BY customer.CustomerKey, customer.FirstName, customer.LastName
HAVING COUNT(DISTINCT dpc.ProductCategoryKey) > 1
ORDER BY
	CategoriesPurchased DESC,
	customer.LastName,
	customer.Firstname;

--Return the average time (in days) between a customer's first and second internet order. 
--(Hint: you'll need DimDate join twice or a self-join/window function on FactInternetSales.)

WITH CustomerOrders AS (
    SELECT DISTINCT fis.CustomerKey, fis.SalesOrderNumber, dd.FullDateAlternateKey AS OrderDate
    FROM FactInternetSales AS fis
    JOIN DimDate AS dd ON fis.OrderDateKey = dd.DateKey
),
RankedOrders AS (
    SELECT CustomerKey, OrderDate,
           ROW_NUMBER() OVER (PARTITION BY CustomerKey ORDER BY OrderDate) AS OrderNumber
    FROM CustomerOrders
)
SELECT AVG(DATEDIFF(DAY, f.OrderDate, s.OrderDate)) AS AverageDaysBetween
FROM RankedOrders f
JOIN RankedOrders s ON f.CustomerKey = s.CustomerKey
WHERE f.OrderNumber = 1 AND s.OrderNumber = 2;
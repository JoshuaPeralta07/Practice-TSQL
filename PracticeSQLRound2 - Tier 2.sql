USE AdventureWorksDW2025;
--Round 2
--Tier 2

--Using a recursive CTE, list every employee who reports
--(directly or indirectly) up to a given manager's EmployeeKey,
--along with their level in the hierarchy (0 = the manager themself).

WITH EmployeeHeirarchy AS
(
	SELECT EmployeeKey, FirstName + ' ' + LastName AS EmployeeName, ParentEmployeeKey,
	0 AS HeirarchyLevel
	FROM DimEmployee
    WHERE EmployeeKey = 112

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
ORDER BY HeirarchyLevel;

--Return a running (cumulative) total of internet sales by
--month, resetting at the start of each calendar year. (Hint:
--SUM(...) OVER (PARTITION BY ... ORDER BY ...).)

SELECT dd.CalendarYear, dd.MonthNumberOfYear, dd.EnglishMonthName,
       SUM(fis.SalesAmount) AS MonthlySales,
       SUM(SUM(fis.SalesAmount)) OVER (
           PARTITION BY dd.CalendarYear
           ORDER BY dd.MonthNumberOfYear
       ) AS RunningTotal
FROM FactInternetSales AS fis
INNER JOIN DimDate AS dd
    ON fis.OrderDateKey = dd.DateKey
GROUP BY dd.CalendarYear, dd.MonthNumberOfYear, dd.EnglishMonthName
ORDER BY dd.CalendarYear, dd.MonthNumberOfYear;

--Find which promotion is associated with the largest
--total sales value.

SELECT TOP 1 promo.PromotionKey, promo.EnglishPromotionName,
SUM(fis.SalesAmount) AS TotalSalesValue
FROM FactInternetSales AS fis
INNER JOIN DimPromotion AS promo
ON fis.PromotionKey = promo.PromotionKey
GROUP BY promo.PromotionKey, promo.EnglishPromotionName
ORDER BY TotalSalesValue DESC;

--For each sales territory, return its sales as a percentage
--of total company sales. (Hint: a window SUM(...) OVER () with no PARTITION BY 
--gives you the grand total alongside each grouped row.)

SELECT dst.SalesTerritoryKey, dst.SalesTerritoryCountry,
       SUM(fis.SalesAmount) AS TerritorySales,
       ROUND(
           SUM(fis.SalesAmount) * 100.0 / SUM(SUM(fis.SalesAmount)) OVER (),
       2) AS PercentageOfSales
FROM FactInternetSales AS fis
INNER JOIN DimSalesTerritory AS dst
    ON fis.SalesTerritoryKey = dst.SalesTerritoryKey
GROUP BY dst.SalesTerritoryKey, dst.SalesTerritoryCountry
ORDER BY PercentageOfSales DESC;

--Find all products that have never been sold via
--FactInternetSales. (Hint: LEFT JOIN + IS NULL, or NOT EXISTS.)
SELECT prod.ProductKey, prod.EnglishProductName
FROM DimProduct AS prod
LEFT JOIN FactInternetSales AS fis
ON prod.ProductKey = fis.ProductKey
WHERE fis.ProductKey IS NULL;
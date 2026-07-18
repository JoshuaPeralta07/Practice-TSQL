USE AdventureWorksDW2025
--Round 2
--Tier 1

--Total reseller sales by employee (salesperson).
SELECT emp.FirstName + ' ' + emp.LastName AS SalesPerson,
SUM(frs.SalesAmount) AS ResellerSales
FROM FactResellerSales AS frs
INNER JOIN DimEmployee AS emp
ON frs.EmployeeKey = emp.EmployeeKey
GROUP BY emp.FirstName, emp.LastName;

--List every employee alongside their manager's name. (Hint:
--DimEmployee has a ParentEmployeeKey pointing back to
--another row in the same table — this needs a self-join.)

SELECT de.FirstName + ' ' + de.LastName AS EmployeeName,
dm.FirstName + ' ' + dm.LastName AS ManagerName
FROM DimEmployee AS de
LEFT JOIN DimEmployee AS dm
ON de.ParentEmployeeKey = dm.EmployeeKey;

--Find promotions with total attributed internet sales over $50,000.
SELECT promo.EnglishPromotionName AS PromotionName,
SUM(fis.SalesAmount) AS TotalInternetSales
FROM FactInternetSales AS fis
INNER JOIN DimPromotion AS promo
ON fis.PromotionKey = promo.PromotionKey
GROUP BY promo.EnglishPromotionName
HAVING SUM(fis.SalesAmount) > 50000;

--Count resellers by country

SELECT COUNT(dr.ResellerName) AS NumberOfResellers,
dg.EnglishCountryRegionName
FROM DimReseller AS dr
INNER JOIN DimGeography AS dg
ON dr.GeographyKey = dg.GeographyKey
GROUP BY dg.EnglishCountryRegionName;

--Total internet sales by currency.
SELECT dc.CurrencyName,
SUM(fis.SalesAmount) AS TotalInternetSales
FROM FactInternetSales AS fis
INNER JOIN DimCurrency AS dc
ON fis.CurrencyKey = dc.CurrencyKey
GROUP BY dc.CurrencyName;
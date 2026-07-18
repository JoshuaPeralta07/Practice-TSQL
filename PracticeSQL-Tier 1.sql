USE AdventureWorksDW2025;
--TIER 1
--List the top 10 customers by total internet sales amount (name + total).
SELECT TOP 10 
dc.FirstName + ' ' + dc.LastName AS CustomerName,
SUM(fis.SalesAmount) AS TotalInternetSales
FROM FactInternetSales AS fis
JOIN DimCustomer AS dc
ON fis.CustomerKey = dc.CustomerKey
GROUP BY dc.Firstname, dc.LastName
ORDER BY TotalInternetSales DESC;

--Return the number of distinct products sold via FactInternetSales.
SELECT COUNT(DISTINCT dp.EnglishProductName) AS NumberOfDistinctProd
FROM FactInternetSales AS fis
JOIN DimProduct AS dp
ON fis.ProductKey = dp.ProductKey;

--Return total reseller sales by reseller business type.
SELECT dr.BusinessType, SUM(frs.SalesAmount) AS TotalResellerSales
FROM FactResellerSales AS frs
JOIN DimReseller AS dr
ON frs.ResellerKey = dr.ResellerKey
GROUP BY dr.BusinessType;

--Find all product subcategories that belong to the "Bikes" category.
SELECT dps.EnglishProductSubCategoryName AS Product_SubCategory
FROM DimProductCategory AS dpc
JOIN DimProductSubcategory AS dps
ON dpc.ProductCategoryKey = dps.ProductCategoryKey
WHERE dpc.EnglishProductCategoryName = 'Bikes';

--Return total internet sales by calendar year and calendar quarter.
SELECT dd.CalendarYear, dd.CalendarQuarter, SUM(fis.SalesAmount) AS TotalInternetSales
FROM FactInternetSales AS fis
JOIN DimDate AS dd
ON fis.OrderDateKey = dd.DateKey
GROUP BY dd.CalendarYear, dd.CalendarQuarter
ORDER BY dd.CalendarYear;

--Find sales territories where average order (line) amount exceeds $500.
SELECT dst.SalesTerritoryRegion AS Region,
AVG(fis.SalesAmount) AS AverageOrderLine
FROM FactInternetSales AS fis
JOIN DimSalesTerritory AS dst
ON fis.SalesTerritoryKey = dst.SalesTerritoryKey
GROUP BY dst.SalesTerritoryRegion
HAVING AVG(fis.SalesAmount) > 500
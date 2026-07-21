USE AdventureWorksDW2025;
GO

--Question 1 — CREATE + dummy data + JOIN + INSERT INTO another table
--Create two small tables of your own design: dbo.Students 
--(a student ID, name, and a MajorID foreign key) and dbo.Majors (a
--major ID and major name). Populate both with a handful of rows. 
--Then, using a JOIN between them, insert a combined result —
--student name alongside their major name — into a new third table, dbo.StudentMajorSummary.

CREATE TABLE Students (
	StudentID INT PRIMARY KEY,
	Name NVARCHAR(50),
	MajorID INT 
	
	CONSTRAINT FK_Majors
	FOREIGN KEY(MajorID) REFERENCES Majors(MajorID)
);

CREATE TABLE Majors (
	MajorID INT PRIMARY KEY,
	MajorName NVARCHAR(50)
);

INSERT INTO Majors (MajorId, MajorName)
VALUES (1, 'IT'), (2, 'HR'), (3, 'Marketing'), (4, 'Finance');

INSERT INTO Students (StudentID, Name, MajorID)
VALUES (1, 'Mike Hawk', 1), (2, 'Hugh Janus', 2), (3, 'Steph Curry', 4), (4, 'Leo Messi', 3);

CREATE TABLE StudentMajorSummary (
	StudentMajorSummaryID INT IDENTITY(1,1) PRIMARY KEY,
	StudentName NVARCHAR(50),
	MajorName NVARCHAR(50)
);


INSERT INTO StudentMajorSummary (StudentName, MajorName)
SELECT stud.Name, maj.MajorName
FROM Students AS stud
INNER JOIN Majors AS maj
ON stud.MajorID = maj.MajorID;

SELECT * FROM StudentMajorSummary;
GO

--Question 2 — UPDATE one table based on a JOIN to another
--Using your restored AdventureWorksDW database (work against a _Practice copy, not the real tables): 
--give a 15% price increase to every product belonging to the "Helmets" subcategory,
--using an UPDATE with a JOIN — not a subquery this time.

SELECT dpp.ProductKey, dpp.ListPrice
FROM DimProduct_Practice AS dpp
INNER JOIN DimProductSubcategory AS dps
ON dpp.ProductSubcategoryKey = dps.ProductSubcategoryKey
WHERE dps.EnglishProductSubcategoryName = 'Helmets';

UPDATE dpp
SET dpp.ListPrice = dpp.ListPrice * 1.15
FROM DimProduct_Practice AS dpp
INNER JOIN DimProductSubcategory AS dps
ON dpp.ProductSubcategoryKey = dps.ProductSubcategoryKey
WHERE dps.EnglishProductSubcategoryName = 'Helmets';


SELECT dpp.ProductKey, dpp.ListPrice
FROM DimProduct_Practice AS dpp
INNER JOIN DimProductSubcategory AS dps
ON dpp.ProductSubcategoryKey = dps.ProductSubcategoryKey
WHERE dps.EnglishProductSubcategoryName = 'Helmets';



--Question 3 — DELETE from one table based on a condition in a joined table
--Still against your _Practice copies: delete all rows from 
--your FactInternetSales_Practice table where the related customer
--(via DimCustomer) has no EmailAddress on file (i.e. EmailAddress IS NULL). 
--Remember to check what you're about to delete before running the DELETE.

SELECT dc.CustomerKey, dc.EmailAddress
FROM FactInternetSales_Practice AS fisp
INNER JOIN DimCustomer_Practice AS dc
ON fisp.CustomerKey = dc.CustomerKey;

DELETE fisp
FROM FactInternetSales_Practice fisp
INNER JOIN DimCustomer_Practice AS dc
ON fisp.CustomerKey = dc.CustomerKey
WHERE dc.EmailAddress IS NULL;


--Question 4 — Full CREATE + MERGE + stored procedure exercise
--Design and build this yourself, end to end, using a domain you haven't 
--used yet this week (not Pets, Books, or Departments — pick something new, 
--e.g. Movies, Recipes, Tools, whatever comes to mind):
--A target table with an auto-incrementing primary key and at least 3 other columns.
--5 initial rows of dummy data.
--A staging/source table with the same shape, but the ID column is a plain INT, not identity/PK.
--Populate the source table: one row copied from the target with one field changed, and one brand-new row with a NULL ID.
--A stored procedure containing a MERGE that correctly updates the changed row and inserts the new one.
--Run it, and validate the result actually looks correct — don't just confirm it executed without error.


CREATE TABLE Movies (
	MovieID INT IDENTITY(1,1) PRIMARY KEY,
	MovieName NVARCHAR(50),
	MovieYear SMALLINT,
	Genre NVARCHAR(50)
);

CREATE TABLE sourceMovies (
	MovieID INT,
	MovieName NVARCHAR(50),
	MovieYear SMALLINT,
	Genre NVARCHAR(50)
);

INSERT INTO Movies(MovieName, MovieYear, Genre)
VALUES ('John Wick', 2018, 'Action'), ('Deuce Biggalow', 2004, 'Comedy'),
('Bleach', 2000, 'Anime'), ('Spider-man', 2026, 'Action'), ('Futurama', 1998, 'Comedy')

INSERT INTO sourceMovies(MovieId, MovieName, MovieYear, Genre)
VALUES (1, 'Avengers', 2026, 'Action'), (NULL, 'Tropic Thunder', 2013, 'Comedy');
GO

CREATE PROCEDURE usp_Movies
AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		MERGE INTO Movies AS target
		USING sourceMovies AS source
		ON target.MovieID = source.MovieID

		WHEN MATCHED AND (target.MovieName <> source.MovieName OR target.MovieYear <> source.MovieYear OR target.Genre <> source.Genre) THEN
			UPDATE SET
				target.MovieName = source.MovieName,
				target.MovieYear = source.MovieYear,
				target.Genre = source.Genre

		WHEN NOT MATCHED THEN
			INSERT (MovieName, MovieYear, Genre)
			VALUES(source.MovieName, source.MovieYear, source.Genre);

		COMMIT TRANSACTION;
	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH

END

EXEC usp_Movies;

SELECT * FROM Movies;


--Question 5 — Theory, answer in writing (or say it out loud to yourself, then write a summary)
--In your own words, explain: why would a data warehouse team choose 
--to implement a dimension as SCD Type 2 instead of Type 1, 
--and what's the actual mechanical difference in how you'd implement each in SQL Server? 
--Aim for what you could say clearly in under 90 seconds if asked live.

A data warehouse team would choose to implement
a dimension as SCD Type 2 instead of Type 1 because they want to keep the historical
data. Some data in the data warehouse can change and by not keeping the historical record it would
be impossible to trace on what data has changed.

I would implement a Type 1 in SQL Server by using Merge queries and for Type 2
a standard update and insert queries.
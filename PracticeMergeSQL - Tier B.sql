--MERGE PRACTICE
--TIER B

USE AdventureWorksDW2025;
GO
--Turn problem 1 into a stored procedure usp_SyncCustomers with 
--no parameters — it should just run the MERGE against
--the existing staging table whenever called.



CREATE PROCEDURE usp_SyncCustomers
AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		MERGE INTO DimCustomer_Practice AS target
		USING sourceCustomers AS source
		ON target.CustomerKey = source.CustomerKey

		WHEN MATCHED AND (target.EmailAddress <> source.EmailAddress OR target.Phone <> source.Phone) THEN
			UPDATE SET
				target.EmailAddress = source.EmailAddress,
				target.Phone = source.Phone

		WHEN NOT MATCHED THEN
			INSERT (EmailAddress, Phone)
			VALUES (source.EmailAddress, source.Phone)


		OUTPUT
			$action,
			COALESCE(deleted.CustomerKey, inserted.CustomerKey),
			deleted.EmailAddress,
			deleted.Phone,
			inserted.EmailAddress,
			inserted.Phone
		INTO dbo.MergeAuditLog(ActionType,CustomerKey, Old_EmailAddress, Old_Phone, New_EmailAddress, New_Phone);

	
		COMMIT TRANSACTION;
	
	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH

END;
GO

EXEC usp_SyncCustomers;


SELECT  CustomerKey, EmailAddress, Phone FROM DimCustomer_Practice;

SELECT * FROM sourceCustomers;
GO

--Write a stored procedure usp_SyncSingleCustomer that 
--takes @CustomerKey, @EmailAddress, and @Phone as parameters
--and merges just that one row — no separate staging table needed. 
--(Hint: the USING clause of a MERGE can be a
--derived table built directly from a SELECT of your parameters,
--instead of a real table.)
--    CustomerKey  INT,
--    EmailAddress NVARCHAR(50),
--    Phone        NVARCHAR(25)

 SET IDENTITY_INSERT dbo.DimCustomer_Practice ON;
 GO

CREATE PROCEDURE usp_SyncSingleCustomer
	@CustomerKey INT,
	@EmailAddress NVARCHAR(50),
	@Phone NVARCHAR(25)
AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		MERGE INTO DimCustomer_Practice AS target
		USING (
			SELECT 
				@CustomerKey AS CustomerKey,
				@EmailAddress AS EmailAddress,
				@Phone AS Phone
		) AS source
		ON target.CustomerKey = source.CustomerKey

		WHEN MATCHED AND (target.EmailAddress <> source.EmailAddress OR target.Phone <> source.Phone)
		THEN
			UPDATE SET
				target.EmailAddress = source.EmailAddress,
				target.Phone = source.Phone

		WHEN NOT MATCHED THEN
			INSERT (CustomerKey, EmailAddress, Phone)
			VALUES (source.CustomerKey, source.EmailAddress, source.Phone)

		OUTPUT
			$action,
			COALESCE(deleted.CustomerKey, inserted.CustomerKey),
			deleted.EmailAddress,
			deleted.Phone,
			inserted.EmailAddress,
			inserted.Phone
		INTO dbo.MergeAuditLog (ActionType,CustomerKey, Old_EmailAddress, Old_Phone, New_EmailAddress, New_Phone);

		COMMIT TRANSACTION;

	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH

END;
GO

EXEC usp_SyncSingleCustomer @CustomerKey = 12199, @EmailAddress = 'penny15@adventure-works.com', @Phone = '229-555-0190';
GO

--Build a small inventory sync scenario:
--CREATE TABLE dbo.Inventory_Practice (ProductKey INT PRIMARY KEY, StockQty INT);
--CREATE TABLE dbo.sourceInventory (ProductKey INT, StockQty INT);
--Insert a handful of rows into each, with some overlapping ProductKeys (with different StockQty) and one or two new ones
--only in the source. Write a stored procedure usp_SyncInventory that runs the MERGE (update changed stock, insert new
--products) and then returns a summary — a count of how many rows were inserted vs. updated. (Hint: OUTPUT $action INTO 
--@SomeTableVariable, then SELECT ... GROUP BY on that table variable.)

--INSERT INTO dbo.Inventory_Practice (ProductKey, StockQty)
--VALUES (1001, 200), (1002, 300), (1003, 100), (1004, 250), (1005, 412);

--SELECT * FROM Inventory_Practice;

--INSERT INTO dbo.sourceInventory (ProductKey, StockQty)
--VALUES (1001, 240), (1002, 310), (1003, 89), (1004, 250), (1005, 400), (1006, 231), (1007, 87),
--(1008, 260), (1009, 321), (1010, 25);


CREATE PROCEDURE usp_SyncInventory
AS
BEGIN
	SET NOCOUNT ON;

	BEGIN TRY
		BEGIN TRANSACTION;

		DECLARE @MergeSummary TABLE
		(
			ActionTaken VARCHAR(10)
		);

		MERGE INTO dbo.Inventory_Practice AS target
		USING dbo.sourceInventory AS source
		ON target.ProductKey = source.ProductKey

		WHEN MATCHED AND (target.StockQty <> source.StockQty) THEN
			UPDATE SET target.StockQty = source.StockQty

		WHEN NOT MATCHED THEN
			INSERT (ProductKey, StockQty)
			VALUES (source.ProductKey, source.StockQty)

		OUTPUT
			$action INTO @MergeSummary;

		COMMIT TRANSACTION;

	END TRY

	BEGIN CATCH
		ROLLBACK TRANSACTION;
		THROW;
	END CATCH

	SELECT ActionTaken, COUNT(*) AS NumOfRows
	FROM @MergeSummary
	GROUP BY ActionTaken;

END;
GO

EXEC usp_SyncInventory;


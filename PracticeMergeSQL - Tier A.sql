USE AdventureWorksDW2025;

--SETUP

--SELECT * INTO dbo.DimCustomer_Practice FROM DimCustomer;

--CREATE TABLE dbo.sourceCustomers (
--    CustomerKey  INT,
--    EmailAddress NVARCHAR(50),
--    Phone        NVARCHAR(25)
--);

--Test data verification
SELECT TOP 5 CustomerKey, EmailAddress, Phone FROM DimCustomer_Practice;

--Insert two rows into sourceCustomers: one using a CustomerKey you confirmed exists (with a changed
--email/phone), one using a CustomerKey you confirmed does not exist. Write a MERGE statement against
--DimCustomer_Practice that updates the matched row and inserts the new one.

INSERT INTO dbo.sourceCustomers(CustomerKey, EmailAddress, Phone)
VALUES (12194, 'destiny69@adventure-works.com', '698-555-0119'), (12198, 'bob21@adcenture-works.com', '123-555-0140');

--Extend the scenario: build a small 5-row subset table DimCustomer_Small (using SELECT TOP 5 * INTO) and a
--sourceCustomers_Sync table containing only 3 of those 5 CustomerKey values — representing "the full, authoritative
--list of customers that should exist." Write a MERGE with all three clauses (WHEN MATCHED, WHEN NOT MATCHED BY TARGET,
--WHEN NOT MATCHED BY SOURCE THEN DELETE) so that the 2 customers missing from the source get deleted from the
--target.

SELECT TOP 5 CustomerKey, EmailAddress, Phone INTO dbo.DimCustomer_Small FROM DimCustomer;

SELECT CustomerKey, EmailAddress, Phone
INTO sourceCustomers_Sync
FROM DimCustomer_Small
WHERE CustomerKey IN (11000, 11001, 11002);

CREATE TABLE dbo.MergeAuditLog(
	ActionType NVARCHAR(10),
	CustomerKey INT,
	Old_EmailAddress NVARCHAR(50),
	Old_Phone NVARCHAR(25),
	New_EmailAddress NVARCHAR(50),
	New_Phone NVARCHAR(25),
	ChangedDate DATETIME DEFAULT GETDATE()
);

MERGE INTO DimCustomer_Small AS target
USING sourceCustomers_Sync AS source
ON target.CustomerKey = source.CustomerKey

WHEN MATCHED THEN
	UPDATE SET
		target.EmailAddress = source.EmailAddress,
		target.Phone = source.Phone

WHEN NOT MATCHED THEN
	INSERT(CustomerKey,EmailAddress, Phone)
	VALUES(source.CustomerKey, source.EmailAddress, source.Phone)

WHEN NOT MATCHED BY SOURCE THEN
	DELETE

OUTPUT
	$action,
	COALESCE(deleted.CustomerKey, inserted.CustomerKey),
	deleted.EmailAddress,
	deleted.Phone,
	inserted.EmailAddress,
	inserted.Phone
INTO dbo.MergeAuditLog(ActionType,CustomerKey, Old_EmailAddress, Old_Phone, New_EmailAddress, New_Phone);

SELECT * FROM MergeAuditLog;
USE MediStore_Project;
GO

-- 2.2 UPDATE ------------------------------------------------------------------

-- Update one customer's phone number
UPDATE dbo.Customers
SET Phone = '+37060099999'
WHERE CustomerID = 1;

-- Update a product price (OrderDetails.UnitPrice keeps the old price
-- for past sales, so historical orders are not affected)
UPDATE dbo.Products
SET Price = 19.90
WHERE ProductID = 1;

SELECT * FROM dbo.Customers WHERE CustomerID = 1;
SELECT * FROM dbo.Products  WHERE ProductID  = 1;
GO


-- 2.3 DELETE and TRUNCATE ------------------------------------------------

-- (a) Real conditional delete: add a temporary row, then remove it
INSERT INTO dbo.Categories (CategoryName, Description)
VALUES ('Temporary Category', 'Row created only to demonstrate DELETE');

SELECT * FROM dbo.Categories WHERE CategoryName = 'Temporary Category';

DELETE FROM dbo.Categories
WHERE CategoryName = 'Temporary Category';

SELECT COUNT(*) AS TemporaryRowsLeft
FROM dbo.Categories
WHERE CategoryName = 'Temporary Category';
GO

-- (b) Conditional delete inside a manual transaction, then ROLLBACK
--     (so the log keeps its data)
BEGIN TRANSACTION;

    DELETE FROM dbo.InventoryLog
    WHERE LogID = 1;

    SELECT COUNT(*) AS RowsAfterDelete FROM dbo.InventoryLog;   -- one row fewer

ROLLBACK TRANSACTION;

SELECT COUNT(*) AS RowsAfterRollback FROM dbo.InventoryLog;     -- restored
GO

-- (c) Full table truncation inside a manual transaction, then ROLLBACK
BEGIN TRANSACTION;

    TRUNCATE TABLE dbo.InventoryLog;

    SELECT COUNT(*) AS RowsAfterTruncate FROM dbo.InventoryLog; -- 0

ROLLBACK TRANSACTION;

SELECT COUNT(*) AS RowsAfterRollback FROM dbo.InventoryLog;     -- restored
GO

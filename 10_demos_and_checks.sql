USE MediStore_Project;
GO

/* ======================================================================
   6. DEMONSTRATIONS AND CHECKS
   ====================================================================== */

-- 6.1 Function on its own
SELECT dbo.CalculateOrderTotal(1) AS OrderTotal_Order1;

SELECT OrderID, dbo.CalculateOrderTotal(OrderID) AS OrderTotal
FROM dbo.SalesOrders
ORDER BY OrderID;
GO

-- 6.2 Procedure: successful order (creates order + line + payment,
--     the trigger reduces stock and writes an InventoryLog row)
SELECT ProductID, ProductName, StockQuantity AS StockBefore
FROM dbo.Products WHERE ProductID = 1;

DECLARE @OrderID INT;

EXEC dbo.PlaceMedicalOrder
    @CustomerID    = 1,
    @ProductID     = 1,
    @Quantity      = 2,
    @PaymentMethod = 'Credit Card',
    @NewOrderID    = @OrderID OUTPUT;

SELECT @OrderID AS GeneratedOrderID;

SELECT ProductID, ProductName, StockQuantity AS StockAfter
FROM dbo.Products WHERE ProductID = 1;

SELECT * FROM dbo.SalesOrders  WHERE OrderID = @OrderID;
SELECT * FROM dbo.OrderDetails WHERE OrderID = @OrderID;
SELECT * FROM dbo.Payments     WHERE OrderID = @OrderID;
SELECT TOP (1) * FROM dbo.InventoryLog ORDER BY LogID DESC;
GO

-- 6.3 Procedure: failing order (not enough stock) - nothing is saved
DECLARE @FailedOrderID INT;

BEGIN TRY
    EXEC dbo.PlaceMedicalOrder
        @CustomerID    = 1,
        @ProductID     = 3,          -- ECG Machine (only 14 left in stock)
        @Quantity      = 999,
        @PaymentMethod = 'Credit Card',
        @NewOrderID    = @FailedOrderID OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER()  AS ErrorNumber,
           ERROR_MESSAGE() AS ErrorMessage;
END CATCH;

SELECT COUNT(*) AS TotalOrders FROM dbo.SalesOrders;   -- unchanged
GO

-- 6.4 Check: Products.StockQuantity must equal the sum of its InventoryLog rows
SELECT
    p.ProductID,
    p.ProductName,
    p.StockQuantity,
    SUM(l.ChangeQuantity) AS LogTotal,
    CASE WHEN p.StockQuantity = SUM(l.ChangeQuantity) THEN 'OK' ELSE 'MISMATCH' END AS Status
FROM dbo.Products AS p
INNER JOIN dbo.InventoryLog AS l
    ON l.ProductID = p.ProductID
GROUP BY p.ProductID, p.ProductName, p.StockQuantity
ORDER BY p.ProductID;
GO

-- 6.5 Check: every payment must equal its order total
SELECT
    pay.OrderID,
    pay.Amount,
    dbo.CalculateOrderTotal(pay.OrderID) AS OrderTotal,
    CASE WHEN pay.Amount = dbo.CalculateOrderTotal(pay.OrderID) THEN 'OK' ELSE 'MISMATCH' END AS Status
FROM dbo.Payments AS pay
ORDER BY pay.OrderID;
GO

-- 6.6 Check: all required objects exist, and no transaction is left open
SELECT 'Stored procedure' AS ObjectType, name AS ObjectName FROM sys.procedures WHERE name = 'PlaceMedicalOrder'
UNION ALL
SELECT 'Function', name FROM sys.objects WHERE name = 'CalculateOrderTotal' AND type = 'FN'
UNION ALL
SELECT 'Trigger', name FROM sys.triggers WHERE name = 'trg_UpdateInventory'
UNION ALL
SELECT 'View', name FROM sys.views WHERE name = 'OrderSummary';

SELECT @@TRANCOUNT AS OpenTransactions;   -- should be 0
GO

-- 6.7 Trigger on UPDATE and DELETE (everything is rolled back afterwards)
BEGIN TRANSACTION;

    SELECT 'Before' AS Step, ProductID, StockQuantity
    FROM dbo.Products WHERE ProductID = 1;

    -- Customer 1 changes the thermometer line of order 1 from 2 to 3 pieces
    UPDATE dbo.OrderDetails
    SET Quantity = 3
    WHERE OrderID = 1 AND ProductID = 1;

    SELECT 'After UPDATE (stock -1)' AS Step, ProductID, StockQuantity
    FROM dbo.Products WHERE ProductID = 1;

    -- The whole line is removed: its 3 pieces return to stock
    DELETE FROM dbo.OrderDetails
    WHERE OrderID = 1 AND ProductID = 1;

    SELECT 'After DELETE (stock +3)' AS Step, ProductID, StockQuantity
    FROM dbo.Products WHERE ProductID = 1;

    SELECT TOP (3) LogID, ProductID, ChangeQuantity, Reason
    FROM dbo.InventoryLog
    ORDER BY LogID DESC;

ROLLBACK TRANSACTION;

SELECT 'After ROLLBACK' AS Step, ProductID, StockQuantity
FROM dbo.Products WHERE ProductID = 1;
GO

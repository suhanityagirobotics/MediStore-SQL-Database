USE MediStore_Project;
GO

/* ======================================================================
   5a. FUNCTION AND TRIGGER
       (created before the data load so sample sales update stock too)
   ====================================================================== */

-- SQL FUNCTION: total value of one order ------------------------------------
CREATE OR ALTER FUNCTION dbo.CalculateOrderTotal
(
    @OrderID INT
)
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @Total DECIMAL(12,2);

    SELECT @Total = COALESCE(SUM(Quantity * UnitPrice), 0)
    FROM dbo.OrderDetails
    WHERE OrderID = @OrderID;

    RETURN @Total;
END;
GO

-- SQL TRIGGER: keeps stock and InventoryLog in sync with OrderDetails --------
--   INSERT : new order line   -> stock goes down, negative log row
--   DELETE : removed line     -> stock goes back up, positive log row
--   UPDATE : quantity/product -> old quantity returned, new quantity taken
CREATE OR ALTER TRIGGER dbo.trg_UpdateInventory
ON dbo.OrderDetails
AFTER INSERT, UPDATE, DELETE
AS
BEGIN
    SET NOCOUNT ON;

    -- Statement touched no rows: nothing to do
    IF NOT EXISTS (SELECT 1 FROM inserted) AND NOT EXISTS (SELECT 1 FROM deleted)
        RETURN;

    -- UPDATE that changed neither Quantity nor ProductID (e.g. only UnitPrice)
    IF EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
       AND NOT (UPDATE(Quantity) OR UPDATE(ProductID))
        RETURN;

    -- An UPDATE shows up in both pseudo-tables (old row = deleted, new row = inserted)
    DECLARE @IsUpdate BIT =
        CASE WHEN EXISTS (SELECT 1 FROM inserted) AND EXISTS (SELECT 1 FROM deleted)
             THEN 1 ELSE 0 END;

    -- Net change per product: new quantities minus old quantities.
    -- (SUM per product so multi-row statements work correctly.)
    -- If stock would go below 0, CK_Product_Stock raises an error and the
    -- whole statement / transaction is rolled back.
    UPDATE p
    SET p.StockQuantity = p.StockQuantity - n.NetQty
    FROM dbo.Products AS p
    INNER JOIN (
        SELECT ProductID, SUM(Qty) AS NetQty
        FROM (
            SELECT ProductID,  Quantity AS Qty FROM inserted
            UNION ALL
            SELECT ProductID, -Quantity AS Qty FROM deleted
        ) AS x
        GROUP BY ProductID
        HAVING SUM(Qty) <> 0
    ) AS n
        ON n.ProductID = p.ProductID;

    -- Log: new / changed lines leave the warehouse
    --      (a plain INSERT is dated with the order date)
    INSERT INTO dbo.InventoryLog (ProductID, ChangeQuantity, ChangeDate, Reason)
    SELECT i.ProductID,
           -i.Quantity,
           CASE WHEN @IsUpdate = 1 THEN GETDATE() ELSE o.OrderDate END,
           CONCAT(CASE WHEN @IsUpdate = 1 THEN 'Order line updated (new quantity) - Order '
                       ELSE 'Sale - Order ' END, i.OrderID)
    FROM inserted AS i
    INNER JOIN dbo.SalesOrders AS o
        ON o.OrderID = i.OrderID;

    -- Log: removed / replaced lines return to stock
    INSERT INTO dbo.InventoryLog (ProductID, ChangeQuantity, ChangeDate, Reason)
    SELECT d.ProductID,
           d.Quantity,
           GETDATE(),
           CONCAT(CASE WHEN @IsUpdate = 1 THEN 'Order line updated (old quantity returned) - Order '
                       ELSE 'Order line deleted - Order ' END, d.OrderID)
    FROM deleted AS d;
END;
GO

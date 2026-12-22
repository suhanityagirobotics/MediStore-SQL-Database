USE MediStore_Project;
GO

/* ======================================================================
   5b. STORED PROCEDURE (with a manual transaction)
   ====================================================================== */

CREATE OR ALTER PROCEDURE dbo.PlaceMedicalOrder
    @CustomerID    INT,
    @ProductID     INT,
    @Quantity      INT,
    @PaymentMethod VARCHAR(30),
    @NewOrderID    INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    DECLARE @Stock INT;

    BEGIN TRY
        BEGIN TRANSACTION;

        -- Validate customer
        IF NOT EXISTS (SELECT 1 FROM dbo.Customers WHERE CustomerID = @CustomerID)
            THROW 50001, 'Customer does not exist.', 1;

        -- Validate quantity
        IF @Quantity <= 0
            THROW 50002, 'Quantity must be greater than zero.', 1;

        -- Validate product and stock (row is locked until COMMIT / ROLLBACK)
        SELECT @Stock = StockQuantity
        FROM dbo.Products WITH (UPDLOCK, HOLDLOCK)
        WHERE ProductID = @ProductID;

        IF @Stock IS NULL
            THROW 50003, 'Product does not exist.', 1;

        IF @Stock < @Quantity
            THROW 50004, 'Insufficient stock for this product.', 1;

        -- Create the order
        INSERT INTO dbo.SalesOrders (CustomerID, OrderDate, OrderStatus, CurrencyCode)
        VALUES (@CustomerID, GETDATE(), 'Pending', 'EUR');

        SET @NewOrderID = SCOPE_IDENTITY();

        -- Add the product to the order (trigger trg_UpdateInventory fires here)
        INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity, UnitPrice)
        SELECT @NewOrderID, ProductID, @Quantity, Price
        FROM dbo.Products
        WHERE ProductID = @ProductID;

        -- Create the payment record using the function
        INSERT INTO dbo.Payments (OrderID, Amount, PaymentMethod, PaymentStatus, CurrencyCode)
        VALUES (@NewOrderID,
                dbo.CalculateOrderTotal(@NewOrderID),
                @PaymentMethod,
                'Pending',
                'EUR');

        COMMIT TRANSACTION;

        SELECT @NewOrderID                          AS NewOrderID,
               dbo.CalculateOrderTotal(@NewOrderID) AS OrderTotal,
               'EUR'                                AS CurrencyCode,
               'Order created successfully'         AS Message;
    END TRY
    BEGIN CATCH
        IF XACT_STATE() <> 0
            ROLLBACK TRANSACTION;

        THROW;
    END CATCH;
END;
GO

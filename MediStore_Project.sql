/* ======================================================================
   MediStore_Project  -  Medical equipment online store
   Microsoft SQL Server (T-SQL)  -  complete, re-runnable script

   HOW TO RUN
     Open in SSMS / Azure Data Studio and run the whole file (F5).
     WARNING: the script DROPS and re-creates the MediStore_Project
     database each time, so it always starts from a clean state.

   CONTENTS (numbers follow the project brief)
     1. Database design ......... database, tables, keys, indexes
     5. Function & trigger ...... created BEFORE the data load, so the
                                  sample sales also update stock + log
     5. Stored procedure ........ PlaceMedicalOrder (manual transaction)
     2. Data manipulation ....... inserts, updates, deletes, truncate
     3. Data retrieval .......... aggregates, GROUP BY, ORDER BY, paging
     4. Table joins & view ...... 2-table, 3-table, view
     6. Demonstrations .......... run the procedure, verify results

   DESIGN NOTE
     All prices are in EUR, so every order and payment is in EUR.
     CurrencyCode is kept (CHAR(3), default 'EUR') so multi-currency
     support could be added later together with exchange rates.
   ====================================================================== */


/* ======================================================================
   1. DATABASE DESIGN
   ====================================================================== */

-- 1.1 Create the database -------------------------------------------------
USE master;
GO

IF DB_ID('MediStore_Project') IS NOT NULL
BEGIN
    ALTER DATABASE MediStore_Project SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE MediStore_Project;
END;
GO

CREATE DATABASE MediStore_Project;
GO

USE MediStore_Project;
GO

SELECT DB_NAME() AS CurrentDatabase;
GO


-- 1.2 Tables (PK = auto-increment, FK = relationships) --------------------

CREATE TABLE dbo.Customers (
    CustomerID       INT IDENTITY(1,1) NOT NULL,
    FirstName        VARCHAR(50)  NOT NULL,
    LastName         VARCHAR(50)  NOT NULL,
    Email            VARCHAR(100) NOT NULL,
    Phone            VARCHAR(20),
    Address          VARCHAR(200),
    City             VARCHAR(50),
    Country          VARCHAR(50),
    RegistrationDate DATETIME     NOT NULL CONSTRAINT DF_Customers_RegDate DEFAULT GETDATE(),

    CONSTRAINT PK_Customers PRIMARY KEY (CustomerID)
);
GO

CREATE TABLE dbo.Categories (
    CategoryID   INT IDENTITY(1,1) NOT NULL,
    CategoryName VARCHAR(100) NOT NULL,
    Description  VARCHAR(255),

    CONSTRAINT PK_Categories PRIMARY KEY (CategoryID)
);
GO

CREATE TABLE dbo.Suppliers (
    SupplierID    INT IDENTITY(1,1) NOT NULL,
    SupplierName  VARCHAR(100) NOT NULL,
    ContactPerson VARCHAR(100),
    Email         VARCHAR(100),
    Phone         VARCHAR(20),
    Country       VARCHAR(50),
    City          VARCHAR(50),

    CONSTRAINT PK_Suppliers PRIMARY KEY (SupplierID)
);
GO

CREATE TABLE dbo.Products (
    ProductID     INT IDENTITY(1,1) NOT NULL,
    ProductName   VARCHAR(100)  NOT NULL,
    CategoryID    INT           NOT NULL,
    Price         DECIMAL(10,2) NOT NULL,
    StockQuantity INT           NOT NULL CONSTRAINT DF_Products_Stock DEFAULT 0,
    Description   VARCHAR(255),

    CONSTRAINT PK_Products PRIMARY KEY (ProductID),
    CONSTRAINT FK_Products_Categories FOREIGN KEY (CategoryID)
        REFERENCES dbo.Categories (CategoryID),
    CONSTRAINT CK_Product_Price CHECK (Price >= 0),
    CONSTRAINT CK_Product_Stock CHECK (StockQuantity >= 0)
);
GO

-- Junction table: many-to-many between Products and Suppliers
CREATE TABLE dbo.ProductSuppliers (
    ProductSupplierID INT IDENTITY(1,1) NOT NULL,
    ProductID         INT NOT NULL,
    SupplierID        INT NOT NULL,

    CONSTRAINT PK_ProductSuppliers PRIMARY KEY (ProductSupplierID),
    CONSTRAINT FK_ProductSuppliers_Products FOREIGN KEY (ProductID)
        REFERENCES dbo.Products (ProductID),
    CONSTRAINT FK_ProductSuppliers_Suppliers FOREIGN KEY (SupplierID)
        REFERENCES dbo.Suppliers (SupplierID),
    CONSTRAINT UQ_ProductSupplier UNIQUE (ProductID, SupplierID)
);
GO

CREATE TABLE dbo.SalesOrders (
    OrderID      INT IDENTITY(1,1) NOT NULL,
    CustomerID   INT         NOT NULL,
    OrderDate    DATETIME    NOT NULL CONSTRAINT DF_SalesOrders_Date   DEFAULT GETDATE(),
    OrderStatus  VARCHAR(30) NOT NULL CONSTRAINT DF_SalesOrders_Status DEFAULT 'Pending',
    CurrencyCode CHAR(3)     NOT NULL CONSTRAINT DF_SalesOrders_Cur    DEFAULT 'EUR',

    CONSTRAINT PK_SalesOrders PRIMARY KEY (OrderID),
    CONSTRAINT FK_SalesOrders_Customers FOREIGN KEY (CustomerID)
        REFERENCES dbo.Customers (CustomerID),
    CONSTRAINT CK_SalesOrders_Status
        CHECK (OrderStatus IN ('Pending', 'Shipped', 'Delivered', 'Cancelled'))
);
GO

-- Junction table: many-to-many between SalesOrders and Products
CREATE TABLE dbo.OrderDetails (
    OrderDetailID INT IDENTITY(1,1) NOT NULL,
    OrderID       INT           NOT NULL,
    ProductID     INT           NOT NULL,
    Quantity      INT           NOT NULL,
    UnitPrice     DECIMAL(10,2) NOT NULL,   -- price at the time of sale

    CONSTRAINT PK_OrderDetails PRIMARY KEY (OrderDetailID),
    CONSTRAINT FK_OrderDetails_Orders FOREIGN KEY (OrderID)
        REFERENCES dbo.SalesOrders (OrderID),
    CONSTRAINT FK_OrderDetails_Products FOREIGN KEY (ProductID)
        REFERENCES dbo.Products (ProductID),
    CONSTRAINT CK_OrderDetails_Quantity CHECK (Quantity > 0),
    CONSTRAINT CK_OrderDetails_Price    CHECK (UnitPrice >= 0),
    CONSTRAINT UQ_Order_Product UNIQUE (OrderID, ProductID)
);
GO

CREATE TABLE dbo.Payments (
    PaymentID     INT IDENTITY(1,1) NOT NULL,
    OrderID       INT           NOT NULL,
    PaymentDate   DATETIME      NOT NULL CONSTRAINT DF_Payments_Date   DEFAULT GETDATE(),
    Amount        DECIMAL(10,2) NOT NULL,
    PaymentMethod VARCHAR(30),
    PaymentStatus VARCHAR(30)   NOT NULL CONSTRAINT DF_Payments_Status DEFAULT 'Pending',
    CurrencyCode  CHAR(3)       NOT NULL CONSTRAINT DF_Payments_Cur    DEFAULT 'EUR',

    CONSTRAINT PK_Payments PRIMARY KEY (PaymentID),
    CONSTRAINT FK_Payments_Orders FOREIGN KEY (OrderID)
        REFERENCES dbo.SalesOrders (OrderID),
    CONSTRAINT CK_Payment_Amount CHECK (Amount >= 0),
    CONSTRAINT CK_Payments_Status
        CHECK (PaymentStatus IN ('Pending', 'Paid', 'Failed', 'Refunded'))
);
GO

CREATE TABLE dbo.InventoryLog (
    LogID          INT IDENTITY(1,1) NOT NULL,
    ProductID      INT         NOT NULL,
    ChangeQuantity INT         NOT NULL,     -- positive = stock in, negative = stock out
    ChangeDate     DATETIME    NOT NULL CONSTRAINT DF_InventoryLog_Date DEFAULT GETDATE(),
    Reason         VARCHAR(100),

    CONSTRAINT PK_InventoryLog PRIMARY KEY (LogID),
    CONSTRAINT FK_InventoryLog_Products FOREIGN KEY (ProductID)
        REFERENCES dbo.Products (ProductID)
);
GO

-- List the tables that were created
SELECT TABLE_NAME
FROM INFORMATION_SCHEMA.TABLES
WHERE TABLE_TYPE = 'BASE TABLE'
ORDER BY TABLE_NAME;
GO


-- 1.3 Indexes ---------------------------------------------------------------

-- Unique indexes (no duplicates allowed + fast lookups)
CREATE UNIQUE INDEX UX_Customers_Email ON dbo.Customers (Email);
CREATE UNIQUE INDEX UX_Products_Name   ON dbo.Products  (ProductName);

-- Non-unique indexes (speed up joins / filters / sorting on foreign keys)
CREATE INDEX IX_Products_Category        ON dbo.Products         (CategoryID);
CREATE INDEX IX_Orders_Customer          ON dbo.SalesOrders      (CustomerID);
CREATE INDEX IX_Orders_Date              ON dbo.SalesOrders      (OrderDate);
CREATE INDEX IX_OrderDetails_Product     ON dbo.OrderDetails     (ProductID);
CREATE INDEX IX_Payments_Order           ON dbo.Payments         (OrderID);
CREATE INDEX IX_ProductSuppliers_Supplier ON dbo.ProductSuppliers (SupplierID);
CREATE INDEX IX_InventoryLog_Product     ON dbo.InventoryLog     (ProductID);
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


/* ======================================================================
   2. DATA MANIPULATION
   ====================================================================== */

-- 2.1 INSERT (multi-row inserts) -----------------------------------------

INSERT INTO dbo.Categories (CategoryName, Description)
VALUES
('Diagnostic Equipment',  'Equipment used for medical diagnosis'),
('Mobility Equipment',    'Equipment supporting patient mobility'),
('Monitoring Equipment',  'Devices for monitoring patient health'),
('Respiratory Equipment', 'Equipment supporting breathing'),
('Surgical Equipment',    'Equipment used in surgical procedures'),
('Rehabilitation Equipment', 'Physiotherapy and recovery equipment (no products yet)');
GO

INSERT INTO dbo.Customers
    (FirstName, LastName, Email, Phone, Address, City, Country, RegistrationDate)
VALUES
('Lukas',  'Petrauskas', 'lukas@example.com',  '+37060010001',  'Gedimino Avenue 15', 'Vilnius',    'Lithuania',   '2026-01-02'),
('Anna',   'Muller',     'anna@example.com',   '+493012345601', 'Alexanderplatz 10',  'Berlin',     'Germany',     '2026-01-03'),
('Pierre', 'Martin',     'pierre@example.com', '+33142345601',  'Rue de Rivoli 20',   'Paris',      'France',      '2026-01-04'),
('Sophie', 'de Vries',   'sophie@example.com', '+31201234561',  'Damrak 15',          'Amsterdam',  'Netherlands', '2026-01-05'),
('Marco',  'Rossi',      'marco@example.com',  '+390212345601', 'Via Roma 25',        'Milan',      'Italy',       '2026-01-06'),
('Elena',  'Garcia',     'elena@example.com',  '+34911234561',  'Gran Via 30',        'Madrid',     'Spain',       '2026-01-07'),
('Jakub',  'Nowak',      'jakub@example.com',  '+48221234561',  'Marszalkowska 12',   'Warsaw',     'Poland',      '2026-01-08'),
('Erik',   'Andersson',  'erik@example.com',   '+46812345601',  'Drottninggatan 18',  'Stockholm',  'Sweden',      '2026-01-09'),
('Mads',   'Nielsen',    'mads@example.com',   '+4532123456',   'Stroget 22',         'Copenhagen', 'Denmark',     '2026-01-10'),
('Petra',  'Novakova',   'petra@example.com',  '+420212345601', 'Wenceslas Square 8', 'Prague',     'Czechia',     '2026-01-11'),
('Ieva',   'Jonaite',    'ieva@example.com',   '+37060010002',  'Pilies Street 5',    'Vilnius',    'Lithuania',   '2026-01-12');
GO

INSERT INTO dbo.Suppliers (SupplierName, ContactPerson, Email, Phone, Country, City)
VALUES
('MedTech Solutions GmbH',  'Hans Weber',       'hans@medtech.example',      '+498912345601', 'Germany',     'Munich'),
('EuroMedical Supplies BV', 'Jan de Vries',     'jan@euromedical.example',   '+311012345601', 'Netherlands', 'Rotterdam'),
('Sante Equipment SAS',     'Pierre Dubois',    'pierre@sante.example',      '+33472123456',  'France',      'Lyon'),
('Nordic Healthcare AB',    'Erik Svensson',    'erik@nordic.example',       '+46822334455',  'Sweden',      'Stockholm'),
('MedItalia SRL',           'Giulia Bianchi',   'giulia@meditalia.example',  '+390212345678', 'Italy',       'Milan'),
('Baltic Medical UAB',      'Tomas Kazlauskas', 'tomas@balticmed.example',   '+37052345678',  'Lithuania',   'Vilnius');
GO

INSERT INTO dbo.Products (ProductName, CategoryID, Price, StockQuantity, Description)
VALUES
('Digital Thermometer',     1,   18.50, 100, 'Digital body temperature measurement device'),
('Blood Pressure Monitor',  1,   65.00,  50, 'Automatic blood pressure monitoring device'),
('ECG Machine',             1, 1250.00,  15, 'Portable electrocardiogram machine'),
('Wheelchair',              2,  285.00,  25, 'Manual folding wheelchair'),
('Walking Stick',           2,   32.00,  80, 'Adjustable walking support'),
('Patient Monitor',         3, 1850.00,  12, 'Multi-parameter patient monitoring device'),
('Pulse Oximeter',          3,   42.50,  60, 'Device measuring blood oxygen saturation'),
('Oxygen Concentrator',     4, 1150.00,  18, 'Portable oxygen concentrator'),
('Nebulizer',               4,   75.00,  40, 'Respiratory nebulizer machine'),
('Surgical Light',          5, 1450.00,  10, 'LED operating theatre surgical light'),
('Surgical Instrument Set', 5,  250.00,  20, 'Professional surgical instrument kit'),
('Digital Stethoscope',     1,  165.00,  30, 'Electronic digital stethoscope');
GO

-- Many-to-many link rows (Products <-> Suppliers)
INSERT INTO dbo.ProductSuppliers (ProductID, SupplierID)
VALUES
(1, 1), (1, 6),
(2, 1), (2, 2),
(3, 3),
(4, 4), (4, 5),
(5, 6),
(6, 2), (6, 3),
(7, 1), (7, 4),
(8, 5), (8, 6),
(9, 4),
(10, 3), (10, 5),
(11, 2),
(12, 1);
GO

INSERT INTO dbo.SalesOrders (CustomerID, OrderDate, OrderStatus, CurrencyCode)
VALUES
(1,  '2026-02-05', 'Delivered', 'EUR'),
(2,  '2026-02-08', 'Delivered', 'EUR'),
(3,  '2026-02-12', 'Shipped',   'EUR'),
(4,  '2026-02-15', 'Pending',   'EUR'),
(5,  '2026-02-18', 'Delivered', 'EUR'),
(6,  '2026-02-20', 'Shipped',   'EUR'),
(7,  '2026-02-22', 'Pending',   'EUR'),
(8,  '2026-02-25', 'Delivered', 'EUR'),
(9,  '2026-02-27', 'Delivered', 'EUR'),
(10, '2026-02-28', 'Pending',   'EUR');
GO

-- Opening stock: one log row per product (matches the stock inserted above)
INSERT INTO dbo.InventoryLog (ProductID, ChangeQuantity, ChangeDate, Reason)
VALUES
(1,  100, '2026-01-01', 'Initial stock received'),
(2,   50, '2026-01-01', 'Initial stock received'),
(3,   15, '2026-01-01', 'Initial stock received'),
(4,   25, '2026-01-01', 'Initial stock received'),
(5,   80, '2026-01-01', 'Initial stock received'),
(6,   12, '2026-01-01', 'Initial stock received'),
(7,   60, '2026-01-01', 'Initial stock received'),
(8,   18, '2026-01-01', 'Initial stock received'),
(9,   40, '2026-01-01', 'Initial stock received'),
(10,  10, '2026-01-01', 'Initial stock received'),
(11,  20, '2026-01-01', 'Initial stock received'),
(12,  30, '2026-01-01', 'Initial stock received');
GO

-- Order lines. The trigger trg_UpdateInventory fires for this multi-row insert:
-- it reduces Products.StockQuantity and adds a negative row to InventoryLog.
INSERT INTO dbo.OrderDetails (OrderID, ProductID, Quantity, UnitPrice)
VALUES
(1, 1,  2,   18.50), (1, 7,  1,   42.50),
(2, 2,  1,   65.00), (2, 5,  2,   32.00),
(3, 3,  1, 1250.00), (3, 12, 1,  165.00),
(4, 4,  1,  285.00), (4, 7,  2,   42.50),
(5, 8,  1, 1150.00), (5, 9,  2,   75.00),
(6, 6,  1, 1850.00), (6, 1,  3,   18.50),
(7, 10, 1, 1450.00),
(8, 11, 2,  250.00), (8, 5,  1,   32.00),
(9, 2,  2,   65.00), (9, 9,  1,   75.00),
(10, 12, 2, 165.00), (10, 7, 3,   42.50);
GO

-- Each payment equals the order total; paid orders are Delivered / Shipped
INSERT INTO dbo.Payments (OrderID, PaymentDate, Amount, PaymentMethod, PaymentStatus, CurrencyCode)
VALUES
(1,  '2026-02-05',   79.50, 'Credit Card',   'Paid',    'EUR'),
(2,  '2026-02-08',  129.00, 'Bank Transfer', 'Paid',    'EUR'),
(3,  '2026-02-12', 1415.00, 'Credit Card',   'Paid',    'EUR'),
(4,  '2026-02-15',  370.00, 'Credit Card',   'Pending', 'EUR'),
(5,  '2026-02-18', 1300.00, 'Bank Transfer', 'Paid',    'EUR'),
(6,  '2026-02-20', 1905.50, 'Debit Card',    'Paid',    'EUR'),
(7,  '2026-02-22', 1450.00, 'Credit Card',   'Pending', 'EUR'),
(8,  '2026-02-25',  532.00, 'Bank Transfer', 'Paid',    'EUR'),
(9,  '2026-02-27',  205.00, 'Debit Card',    'Paid',    'EUR'),
(10, '2026-02-28',  457.50, 'Credit Card',   'Pending', 'EUR');
GO

-- Row count of every table after the load
SELECT 'Customers' AS TableName, COUNT(*) AS TotalRecords FROM dbo.Customers
UNION ALL SELECT 'Categories',       COUNT(*) FROM dbo.Categories
UNION ALL SELECT 'Suppliers',        COUNT(*) FROM dbo.Suppliers
UNION ALL SELECT 'Products',         COUNT(*) FROM dbo.Products
UNION ALL SELECT 'ProductSuppliers', COUNT(*) FROM dbo.ProductSuppliers
UNION ALL SELECT 'SalesOrders',      COUNT(*) FROM dbo.SalesOrders
UNION ALL SELECT 'OrderDetails',     COUNT(*) FROM dbo.OrderDetails
UNION ALL SELECT 'Payments',         COUNT(*) FROM dbo.Payments
UNION ALL SELECT 'InventoryLog',     COUNT(*) FROM dbo.InventoryLog;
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


/* ======================================================================
   3. DATA RETRIEVAL
   ====================================================================== */

-- 3.1 Aggregate functions over the whole table (COUNT, SUM, AVG, MAX, MIN)
SELECT
    COUNT(*)           AS TotalProducts,
    SUM(StockQuantity) AS TotalStock,
    AVG(Price)         AS AverageProductPrice,
    MAX(Price)         AS HighestPrice,
    MIN(Price)         AS LowestPrice
FROM dbo.Products;
GO

-- 3.2 ORDER BY ascending and descending
SELECT ProductID, ProductName, Price, StockQuantity
FROM dbo.Products
ORDER BY Price ASC;

SELECT ProductID, ProductName, Price, StockQuantity
FROM dbo.Products
ORDER BY Price DESC;
GO

-- 3.3 GROUP BY: products and average price per category
SELECT
    c.CategoryName,
    COUNT(p.ProductID) AS TotalProducts,
    AVG(p.Price)       AS AveragePrice
FROM dbo.Categories AS c
INNER JOIN dbo.Products AS p
    ON c.CategoryID = p.CategoryID
GROUP BY c.CategoryName
ORDER BY TotalProducts DESC, c.CategoryName ASC;
GO

-- 3.4 GROUP BY: payments per payment method (COUNT, SUM, AVG)
SELECT
    PaymentMethod,
    COUNT(PaymentID) AS TotalPayments,
    SUM(Amount)      AS TotalPaymentAmount,
    AVG(Amount)      AS AveragePayment
FROM dbo.Payments
GROUP BY PaymentMethod
ORDER BY TotalPaymentAmount DESC;
GO

-- 3.5 GROUP BY: revenue per product from the order lines
SELECT
    p.ProductName,
    SUM(od.Quantity)                AS UnitsSold,
    SUM(od.Quantity * od.UnitPrice) AS Revenue
FROM dbo.OrderDetails AS od
INNER JOIN dbo.Products AS p
    ON od.ProductID = p.ProductID
GROUP BY p.ProductName
ORDER BY Revenue DESC;
GO

-- 3.6 Pagination with OFFSET ... FETCH NEXT (5 products per page)
DECLARE @PageNumber INT = 1;
DECLARE @PageSize   INT = 5;

SELECT ProductID, ProductName, Price
FROM dbo.Products
ORDER BY ProductID
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;                     -- page 1

SET @PageNumber = 2;

SELECT ProductID, ProductName, Price
FROM dbo.Products
ORDER BY ProductID
OFFSET (@PageNumber - 1) * @PageSize ROWS
FETCH NEXT @PageSize ROWS ONLY;                     -- page 2
GO


/* ======================================================================
   4. TABLE JOINS AND VIEW
   ====================================================================== */

-- 4.1 Two-table joins ------------------------------------------------------

-- INNER JOIN: products with their category
SELECT p.ProductName, c.CategoryName, p.Price
FROM dbo.Products AS p
INNER JOIN dbo.Categories AS c
    ON p.CategoryID = c.CategoryID
ORDER BY c.CategoryName, p.ProductName;

-- LEFT JOIN: every customer, even those with no orders
SELECT c.CustomerID, c.FirstName, c.LastName, o.OrderID, o.OrderStatus
FROM dbo.Customers AS c
LEFT JOIN dbo.SalesOrders AS o
    ON c.CustomerID = o.CustomerID
ORDER BY c.CustomerID;

-- RIGHT JOIN: every category, even those with no products
SELECT c.CategoryName, p.ProductName
FROM dbo.Products AS p
RIGHT JOIN dbo.Categories AS c
    ON p.CategoryID = c.CategoryID
ORDER BY c.CategoryName;

-- LEFT JOIN + GROUP BY: number of orders per customer
SELECT
    c.CustomerID,
    c.FirstName,
    c.LastName,
    c.Country,
    COUNT(o.OrderID) AS TotalOrders
FROM dbo.Customers AS c
LEFT JOIN dbo.SalesOrders AS o
    ON c.CustomerID = o.CustomerID
GROUP BY c.CustomerID, c.FirstName, c.LastName, c.Country
ORDER BY TotalOrders DESC, c.LastName ASC;
GO

-- 4.2 Three-table joins ----------------------------------------------------

-- Customers + SalesOrders + Payments
SELECT
    c.FirstName,
    c.LastName,
    o.OrderID,
    o.OrderDate,
    o.OrderStatus,
    p.Amount,
    p.CurrencyCode,
    p.PaymentStatus
FROM dbo.Customers AS c
INNER JOIN dbo.SalesOrders AS o
    ON c.CustomerID = o.CustomerID
INNER JOIN dbo.Payments AS p
    ON o.OrderID = p.OrderID
ORDER BY o.OrderID;

-- Products + ProductSuppliers (junction table) + Suppliers: the many-to-many
SELECT
    p.ProductName,
    s.SupplierName,
    s.Country AS SupplierCountry
FROM dbo.Products AS p
INNER JOIN dbo.ProductSuppliers AS ps
    ON p.ProductID = ps.ProductID
INNER JOIN dbo.Suppliers AS s
    ON ps.SupplierID = s.SupplierID
ORDER BY p.ProductName, s.SupplierName;
GO

-- 4.3 View combining three tables (Customers + SalesOrders + Payments) --------
CREATE OR ALTER VIEW dbo.OrderSummary
AS
SELECT
    c.FirstName,
    c.LastName,
    c.Country,
    o.OrderID,
    o.OrderDate,
    o.OrderStatus,
    p.Amount,
    p.CurrencyCode,
    p.PaymentStatus
FROM dbo.Customers AS c
INNER JOIN dbo.SalesOrders AS o
    ON c.CustomerID = o.CustomerID
INNER JOIN dbo.Payments AS p
    ON o.OrderID = p.OrderID;
GO

SELECT * FROM dbo.OrderSummary ORDER BY OrderID;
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

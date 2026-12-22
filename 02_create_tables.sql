USE MediStore_Project;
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

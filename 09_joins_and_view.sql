USE MediStore_Project;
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

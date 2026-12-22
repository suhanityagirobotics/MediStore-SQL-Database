USE MediStore_Project;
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

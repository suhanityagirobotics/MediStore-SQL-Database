USE MediStore_Project;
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

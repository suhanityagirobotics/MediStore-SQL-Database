USE MediStore_Project;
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

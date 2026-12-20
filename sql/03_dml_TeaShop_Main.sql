
USE TeaShop_Main;
GO

SET NOCOUNT ON;
GO

DELETE FROM dbo.Client_Tasting;
DELETE FROM dbo.Tasting_Tea;
DELETE FROM dbo.PurchaseItem;
DELETE FROM dbo.Purchase;
DELETE FROM dbo.Tasting;
DELETE FROM dbo.LoyaltyCard;
DELETE FROM dbo.Client;
DELETE FROM dbo.Tea;
DELETE FROM dbo.TeaType;
DELETE FROM dbo.Employee;
GO

SET IDENTITY_INSERT dbo.TeaType ON;
INSERT INTO dbo.TeaType (id, name) VALUES
    (1, N'Чорний'),
    (2, N'Зелений'),
    (3, N'Улун'),
    (4, N'Пуер'),
    (5, N'Білий');
SET IDENTITY_INSERT dbo.TeaType OFF;
GO

SET IDENTITY_INSERT dbo.Employee ON;
INSERT INTO dbo.Employee (id, full_name, position) VALUES
    (1, N'Іваненко Марія Петрівна',   N'Продавець-консультант'),
    (2, N'Петренко Олег Іванович',    N'Чайний сомельє'),
    (3, N'Гнатюк Василь Андрійович',  N'Директор'),
    (4, N'Савчук Наталія Миколаївна', N'Комірник');
SET IDENTITY_INSERT dbo.Employee OFF;
GO

SET IDENTITY_INSERT dbo.Tea ON;
INSERT INTO dbo.Tea (id, name, id_type, origin_country, price, stock) VALUES
    (1, N'Ассам',         1, N'Індія',  180.00, 40),
    (2, N'Сенча',         2, N'Японія', 210.00, 60),
    (3, N'Лун Цзін',      2, N'Китай',  320.00, 25),
    (4, N'Да Хун Пао',    3, N'Китай',  450.00, 30),
    (5, N'Те Гуань Інь',  3, N'Китай',  380.00, 35),
    (6, N'Пуер Шу',       4, N'Китай',  290.00, 45),
    (7, N'Бай Му Дань',   5, N'Китай',  340.00, 20);
SET IDENTITY_INSERT dbo.Tea OFF;
GO

SET IDENTITY_INSERT dbo.Client ON;
INSERT INTO dbo.Client (id, full_name, phone, email, registered_at) VALUES
    (1, N'Бойко Олена',      N'+380501110001', N'olena.boiko@example.com',        '20261005'),
    (2, N'Коваль Андрій',    N'+380502220002', NULL,                              '20261012'),
    (3, N'Мельничук Ірина',  N'+380503330003', N'iryna.melnychuk@example.com',    '20261020'),
    (4, N'Шевчук Тарас',     N'+380504440004', NULL,                              '20261101'),
    (5, N'Гриценко Оксана',  N'+380505550005', N'oksana.hrytsenko@example.com',   '20261115');
SET IDENTITY_INSERT dbo.Client OFF;
GO

SET IDENTITY_INSERT dbo.LoyaltyCard ON;
INSERT INTO dbo.LoyaltyCard (id, id_client, discount_percent, issued_at) VALUES
    (1, 1, 10, '20261005'),
    (2, 3,  5, '20261020'),
    (3, 5,  3, '20261115');
SET IDENTITY_INSERT dbo.LoyaltyCard OFF;
GO

SET IDENTITY_INSERT dbo.Purchase ON;
INSERT INTO dbo.Purchase (id, id_client, id_employee, purchase_date) VALUES
    ( 1, 1, 1, '20261103 10:15:00'),
    ( 2, 1, 1, '20261112 12:40:00'),
    ( 3, 1, 2, '20261124 16:05:00'),
    ( 4, 2, 1, '20261107 11:30:00'),
    ( 5, 3, 1, '20261102 09:50:00'),
    ( 6, 3, 2, '20261109 14:20:00'),
    ( 7, 3, 1, '20261116 17:10:00'),
    ( 8, 3, 1, '20261128 13:00:00'),
    ( 9, 4, 2, '20261105 15:45:00'),
    (10, 4, 1, '20261119 10:25:00');
SET IDENTITY_INSERT dbo.Purchase OFF;
GO

INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price) VALUES
    ( 1, 4, 1, 450.00),  
    ( 1, 2, 1, 210.00),  
    ( 2, 2, 2, 210.00),
    ( 3, 4, 1, 450.00),
    ( 4, 6, 1, 290.00),  
    ( 5, 3, 1, 320.00),  
    ( 6, 2, 1, 210.00),  
    ( 6, 5, 1, 380.00),  
    ( 7, 3, 2, 320.00),
    ( 8, 5, 1, 380.00),
    ( 9, 1, 2, 180.00),  
    (10, 1, 1, 180.00);
GO


SET IDENTITY_INSERT dbo.Tasting ON;
INSERT INTO dbo.Tasting (id, title, tasting_date, id_employee) VALUES
    (1, N'Знайомство з пуером',                    '20261121 17:00:00', 2),
    (2, N'Вечір улунів',                           '20261212 18:00:00', 2),
    (3, N'Зелений чай: від Сенчі до Лун Цзіна',    '20261219 18:00:00', 2);
SET IDENTITY_INSERT dbo.Tasting OFF;
GO

INSERT INTO dbo.Tasting_Tea (id_tasting, id_tea) VALUES
    (1, 6),
    (2, 4), (2, 5),
    (3, 2), (3, 3);
GO

INSERT INTO dbo.Client_Tasting (id_client, id_tasting) VALUES
    (2, 1), (4, 1),
    (1, 2), (2, 2),
    (1, 3), (3, 3), (4, 3);
GO

SELECT N'TeaType' AS [Таблиця], COUNT(*) AS [Записів] FROM dbo.TeaType
UNION ALL SELECT N'Employee',      COUNT(*) FROM dbo.Employee
UNION ALL SELECT N'Tea',           COUNT(*) FROM dbo.Tea
UNION ALL SELECT N'Client',        COUNT(*) FROM dbo.Client
UNION ALL SELECT N'LoyaltyCard',   COUNT(*) FROM dbo.LoyaltyCard
UNION ALL SELECT N'Purchase',      COUNT(*) FROM dbo.Purchase
UNION ALL SELECT N'PurchaseItem',  COUNT(*) FROM dbo.PurchaseItem
UNION ALL SELECT N'Tasting',       COUNT(*) FROM dbo.Tasting
UNION ALL SELECT N'Tasting_Tea',   COUNT(*) FROM dbo.Tasting_Tea
UNION ALL SELECT N'Client_Tasting',COUNT(*) FROM dbo.Client_Tasting;
GO

PRINT N'Тестові дані для TeaShop_Main завантажено.';
GO

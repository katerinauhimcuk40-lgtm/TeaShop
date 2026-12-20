
USE TeaShop_Reports;
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

BEGIN TRANSACTION;

DELETE FROM dbo.Client_Tasting;
DELETE FROM dbo.Tasting_Tea;
DELETE FROM dbo.PurchaseItem;
DELETE FROM dbo.Purchase;
DELETE FROM dbo.Tasting;
DELETE FROM dbo.Tea;
DELETE FROM dbo.TeaType;
DELETE FROM dbo.Client;

INSERT INTO dbo.TeaType (id, name)
SELECT id, name
FROM TeaShop_Main.dbo.TeaType;

INSERT INTO dbo.Tea (id, name, id_type)
SELECT id, name, id_type
FROM TeaShop_Main.dbo.Tea;

INSERT INTO dbo.Client (id, full_name, discount_percent)
SELECT c.id, c.full_name, ISNULL(lc.discount_percent, 0)
FROM TeaShop_Main.dbo.Client AS c
LEFT JOIN TeaShop_Main.dbo.LoyaltyCard AS lc ON lc.id_client = c.id;

INSERT INTO dbo.Purchase (id, id_client, purchase_date)
SELECT id, id_client, purchase_date
FROM TeaShop_Main.dbo.Purchase;

INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price)
SELECT id_purchase, id_tea, quantity, unit_price
FROM TeaShop_Main.dbo.PurchaseItem;

INSERT INTO dbo.Tasting (id, title, tasting_date)
SELECT id, title, tasting_date
FROM TeaShop_Main.dbo.Tasting;

INSERT INTO dbo.Tasting_Tea (id_tasting, id_tea)
SELECT id_tasting, id_tea
FROM TeaShop_Main.dbo.Tasting_Tea;

INSERT INTO dbo.Client_Tasting (id_client, id_tasting)
SELECT id_client, id_tasting
FROM TeaShop_Main.dbo.Client_Tasting;

COMMIT TRANSACTION;
GO

SELECT N'TeaType' AS [Таблиця],
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.TeaType)    AS [БД №1],
       (SELECT COUNT(*) FROM dbo.TeaType)                 AS [БД №2]
UNION ALL SELECT N'Tea',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Tea),
       (SELECT COUNT(*) FROM dbo.Tea)
UNION ALL SELECT N'Client',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Client),
       (SELECT COUNT(*) FROM dbo.Client)
UNION ALL SELECT N'Purchase',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Purchase),
       (SELECT COUNT(*) FROM dbo.Purchase)
UNION ALL SELECT N'PurchaseItem',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.PurchaseItem),
       (SELECT COUNT(*) FROM dbo.PurchaseItem)
UNION ALL SELECT N'Tasting',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Tasting),
       (SELECT COUNT(*) FROM dbo.Tasting)
UNION ALL SELECT N'Tasting_Tea',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Tasting_Tea),
       (SELECT COUNT(*) FROM dbo.Tasting_Tea)
UNION ALL SELECT N'Client_Tasting',
       (SELECT COUNT(*) FROM TeaShop_Main.dbo.Client_Tasting),
       (SELECT COUNT(*) FROM dbo.Client_Tasting);
GO

PRINT N'Імпорт TeaShop_Main -> TeaShop_Reports завершено.';
GO



USE TeaShop_Main;
GO
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#r') IS NOT NULL DROP TABLE #r;
CREATE TABLE #r (
    seq       INT IDENTITY(1,1),
    id        VARCHAR(8)     NOT NULL,
    descr     NVARCHAR(200)  NOT NULL,
    expected  NVARCHAR(400)  NOT NULL,
    actual    NVARCHAR(400)  NULL,
    status    AS (CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END)
);
GO

DECLARE @a NVARCHAR(400), @id INT, @e INT;
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Тестова Клієнтка', @phone = N'+380509990009',
         @email = N'test@example.com', @discount_percent = 7, @id_client = @id OUTPUT;
    SET @a = CONCAT((SELECT discount_percent FROM dbo.LoyaltyCard WHERE id_client = @id), N'|',
                    (SELECT COUNT(*) FROM dbo.Client WHERE id = @id));
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(N'error ', @e);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual)
VALUES ('F1', N'usp_AddClient: клієнт і картка зі знижкою 7', N'7|1', @a);
GO

DECLARE @a NVARCHAR(400), @pid INT, @e INT, @items dbo.PurchaseItemList;
INSERT INTO @items (id_tea, quantity) VALUES (2, 2), (4, 1);
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1, @items = @items, @id_purchase = @pid OUTPUT;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.PurchaseItem WHERE id_purchase = @pid), N'|',
                    (SELECT stock FROM dbo.Tea WHERE id = 2), N'|',
                    (SELECT stock FROM dbo.Tea WHERE id = 4), N'|',
                    (SELECT SUM(quantity * unit_price) FROM dbo.PurchaseItem WHERE id_purchase = @pid));
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(N'error ', @e);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual)
VALUES ('F2', N'usp_AddPurchase: позицій | залишок Сенчі | залишок Да Хун Пао | сума', N'2|58|29|870.00', @a);
GO

DECLARE @a NVARCHAR(400), @pid INT, @e INT, @items dbo.PurchaseItemList;
INSERT INTO @items (id_tea, quantity) VALUES (1, 1000);
BEGIN TRY
    EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1, @items = @items, @id_purchase = @pid OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(@e, N'|', (SELECT stock FROM dbo.Tea WHERE id = 1), N'|', (SELECT COUNT(*) FROM dbo.Purchase));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F3', N'usp_AddPurchase: Ассам x 1000 (помилка | залишок Ассам | покупок)', N'50003|40|10', @a);
GO

DECLARE @a NVARCHAR(400), @pid INT, @e INT, @items dbo.PurchaseItemList;
BEGIN TRY
    EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1, @items = @items, @id_purchase = @pid OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F4', N'usp_AddPurchase: порожній список позицій', N'50001', @a);
GO

DECLARE @a NVARCHAR(400), @pid INT, @e INT, @items dbo.PurchaseItemList;
INSERT INTO @items (id_tea, quantity) VALUES (2, 1), (999, 1);
BEGIN TRY
    EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1, @items = @items, @id_purchase = @pid OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(@e, N'|', (SELECT stock FROM dbo.Tea WHERE id = 2), N'|', (SELECT COUNT(*) FROM dbo.Purchase));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F5', N'usp_AddPurchase: невідомий сорт (помилка | залишок Сенчі | покупок)', N'50002|60|10', @a);
GO

DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) VALUES (1, 5);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual)
VALUES ('F6', N'Друга картка лояльності для клієнта 1', N'2627', @a);
GO

DECLARE @a NVARCHAR(400), @pid INT, @e INT, @items dbo.PurchaseItemList;
INSERT INTO @items (id_tea, quantity) VALUES (2, 2);
BEGIN TRY
    EXEC dbo.usp_AddPurchase @id_client = 999, @id_employee = 1, @items = @items, @id_purchase = @pid OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(@e, N'|', (SELECT stock FROM dbo.Tea WHERE id = 2), N'|', (SELECT COUNT(*) FROM dbo.Purchase));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F7', N'usp_AddPurchase: клієнт 999 (помилка | залишок Сенчі | покупок)', N'547|60|10', @a);
GO

DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRY
    EXEC dbo.usp_SignUpForTasting @id_client = 2, @id_tasting = 1;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F8', N'usp_SignUpForTasting: клієнт 2 уже записаний на дегустацію 1', N'50010', @a);
GO

DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRY
    EXEC dbo.usp_DeleteClient @id_client = 1;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(@e, N'|', (SELECT COUNT(*) FROM dbo.Client WHERE id = 1));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F9', N'usp_DeleteClient: клієнт 1 має покупки (помилка | клієнт існує)', N'50020|1', @a);
GO

DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRY
    EXEC dbo.usp_DeleteClient @id_client = 999;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
INSERT #r (id, descr, expected, actual)
VALUES ('F10', N'usp_DeleteClient: клієнта 999 не існує', N'50021', @a);
GO

DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Client (full_name, phone) VALUES (N'Дубль', N'+380501110001');
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I1', N'Клієнт з телефоном, який уже існує', N'2627', @a);
GO

DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Client (full_name, phone, email) VALUES (N'Дубль', N'+380509990100', N'olena.boiko@example.com');
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I2', N'Клієнт з email, який уже існує', N'2601', @a);
GO

DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) VALUES (2, 101);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%CK[_]LoyaltyCard[_]discount%' THEN N'CK_LoyaltyCard_discount' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I3', N'Знижка 101 %', N'547|CK_LoyaltyCard_discount', @a);
GO

DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) VALUES (2, 100);
    INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) VALUES (4, 0);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(N'error ', @e);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I4', N'Знижки 0 і 100 % допустимі', N'no error', @a);
GO

DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock) VALUES (N'Тест', 1, NULL, 0, 1);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%CK[_]Tea[_]price%' THEN N'CK_Tea_price' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I5', N'Сорт з ціною 0', N'547|CK_Tea_price', @a);
GO

-- I6: від'ємний залишок
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock) VALUES (N'Тест', 1, NULL, 10, -1);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%CK[_]Tea[_]stock%' THEN N'CK_Tea_stock' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I6', N'Сорт із залишком -1', N'547|CK_Tea_stock', @a);
GO

-- I7: кількість у позиції 0
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price) VALUES (1, 3, 0, 10);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%CK[_]PurchaseItem[_]qty%' THEN N'CK_PurchaseItem_qty' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I7', N'Позиція з кількістю 0', N'547|CK_PurchaseItem_qty', @a);
GO

-- I8: сорт двічі в одній покупці
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price) VALUES (1, 4, 1, 450);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I8', N'Той самий сорт удруге в покупці 1', N'2627', @a);
GO

-- I9: видалення сорту, що є в покупках
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Tea WHERE id = 2;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%FK[_]%' THEN N'FK' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I9', N'Видалення сорту Сенча', N'547|FK', @a);
GO

-- I10: видалення виду чаю, до якого належать сорти
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.TeaType WHERE id = 3;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%FK[_]%' THEN N'FK' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I10', N'Видалення виду чаю Улун', N'547|FK', @a);
GO

-- I11: видалення працівника, який оформлював покупки
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Employee WHERE id = 1;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%FK[_]%' THEN N'FK' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I11', N'Видалення працівника Іваненко', N'547|FK', @a);
GO

-- I12: покупка для неіснуючого клієнта
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Purchase (id_client, id_employee) VALUES (999, 1);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @m = ERROR_MESSAGE();
    SET @a = CONCAT(@e, N'|', CASE WHEN @m LIKE N'%FK[_]%' THEN N'FK' ELSE N'other' END);
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I12', N'Покупка для клієнта з кодом 999', N'547|FK', @a);
GO

-- I13: повторний запис клієнта на дегустацію
DECLARE @a NVARCHAR(400), @e INT, @m NVARCHAR(4000);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Client_Tasting (id_client, id_tasting) VALUES (2, 1);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CAST(@e AS NVARCHAR(20));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #r (id, descr, expected, actual) VALUES ('I13', N'Клієнт 2 удруге на дегустацію 1', N'2627', @a);
GO

-- I14: каскадне видалення позицій разом з покупкою
DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Purchase WHERE id = 1;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.PurchaseItem WHERE id_purchase = 1), N'|');
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(N'error ', @e, N'|');
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
SET @a = CONCAT(@a, (SELECT COUNT(*) FROM dbo.PurchaseItem WHERE id_purchase = 1));
INSERT #r (id, descr, expected, actual)
VALUES ('I14', N'Видалення покупки 1: позицій після видалення | після відкоту', N'0|2', @a);
GO

-- I15: каскадне видалення дегустації
DECLARE @a NVARCHAR(400), @e INT;
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Tasting WHERE id = 3;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.Tasting_Tea WHERE id_tasting = 3), N'|',
                    (SELECT COUNT(*) FROM dbo.Client_Tasting WHERE id_tasting = 3), N'|');
END TRY
BEGIN CATCH
    SET @e = ERROR_NUMBER();
    SET @a = CONCAT(N'error ', @e, N'|');
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
SET @a = CONCAT(@a, (SELECT COUNT(*) FROM dbo.Tasting_Tea WHERE id_tasting = 3), N'|',
                    (SELECT COUNT(*) FROM dbo.Client_Tasting WHERE id_tasting = 3));
INSERT #r (id, descr, expected, actual)
VALUES ('I15', N'Видалення дегустації 3: сорти | учасники | після відкоту сорти | учасники', N'0|0|2|3', @a);
GO

-- I16: після всіх тестів стан даних початковий
DECLARE @a NVARCHAR(400);
SET @a = CONCAT(N'Client=', (SELECT COUNT(*) FROM dbo.Client),
                N';Purchase=', (SELECT COUNT(*) FROM dbo.Purchase),
                N';Item=', (SELECT COUNT(*) FROM dbo.PurchaseItem),
                N';Card=', (SELECT COUNT(*) FROM dbo.LoyaltyCard),
                N';Stock=', (SELECT SUM(stock) FROM dbo.Tea));
INSERT #r (id, descr, expected, actual)
VALUES ('I16', N'Стан даних після тестів початковий', N'Client=5;Purchase=10;Item=12;Card=3;Stock=255', @a);
GO

/* ==================== Група G. Звіт №4 (БД №2) ==================== */

USE TeaShop_Reports;
GO

-- G5: період 01.11-10.11.2026
DECLARE @from DATE = '20261101', @to DATE = '20261110', @a NVARCHAR(400);
SELECT @a = ISNULL(STRING_AGG(CONCAT(x.full_name, N' ', x.cnt, N'/', x.total, N'/', x.disc, N'/', x.pay), N'; ')
                   WITHIN GROUP (ORDER BY x.full_name), N'(немає даних)')
FROM (
    SELECT c.full_name, COUNT(DISTINCT p.id) AS cnt, SUM(pi.quantity * pi.unit_price) AS total,
           c.discount_percent AS disc,
           CAST(ROUND(SUM(pi.quantity * pi.unit_price) * (100 - c.discount_percent) / 100.0, 2) AS DECIMAL(10,2)) AS pay
    FROM dbo.Client AS c
    JOIN dbo.Purchase AS p ON p.id_client = c.id
    JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
    WHERE p.purchase_date >= @from AND p.purchase_date < DATEADD(DAY, 1, @to)
    GROUP BY c.full_name, c.discount_percent
) AS x;
INSERT #r (id, descr, expected, actual)
VALUES ('G5', N'Звіт №4 за 01.11-10.11.2026',
        N'Бойко Олена 1/660.00/10/594.00; Коваль Андрій 1/290.00/0/290.00; Мельничук Ірина 2/910.00/5/864.50; Шевчук Тарас 1/360.00/0/360.00', @a);
GO

-- G6: період 24.11-24.11.2026 (покупка о 16:05 входить в останній день)
DECLARE @from DATE = '20261124', @to DATE = '20261124', @a NVARCHAR(400);
SELECT @a = ISNULL(STRING_AGG(CONCAT(x.full_name, N' ', x.cnt, N'/', x.total, N'/', x.disc, N'/', x.pay), N'; ')
                   WITHIN GROUP (ORDER BY x.full_name), N'(немає даних)')
FROM (
    SELECT c.full_name, COUNT(DISTINCT p.id) AS cnt, SUM(pi.quantity * pi.unit_price) AS total,
           c.discount_percent AS disc,
           CAST(ROUND(SUM(pi.quantity * pi.unit_price) * (100 - c.discount_percent) / 100.0, 2) AS DECIMAL(10,2)) AS pay
    FROM dbo.Client AS c
    JOIN dbo.Purchase AS p ON p.id_client = c.id
    JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
    WHERE p.purchase_date >= @from AND p.purchase_date < DATEADD(DAY, 1, @to)
    GROUP BY c.full_name, c.discount_percent
) AS x;
INSERT #r (id, descr, expected, actual)
VALUES ('G6', N'Звіт №4 за 24.11-24.11.2026', N'Бойко Олена 1/450.00/10/405.00', @a);
GO

-- G7: період без покупок
DECLARE @from DATE = '20250101', @to DATE = '20250131', @a NVARCHAR(400);
SELECT @a = ISNULL(STRING_AGG(CONCAT(x.full_name, N' ', x.cnt, N'/', x.total, N'/', x.disc, N'/', x.pay), N'; ')
                   WITHIN GROUP (ORDER BY x.full_name), N'(немає даних)')
FROM (
    SELECT c.full_name, COUNT(DISTINCT p.id) AS cnt, SUM(pi.quantity * pi.unit_price) AS total,
           c.discount_percent AS disc,
           CAST(ROUND(SUM(pi.quantity * pi.unit_price) * (100 - c.discount_percent) / 100.0, 2) AS DECIMAL(10,2)) AS pay
    FROM dbo.Client AS c
    JOIN dbo.Purchase AS p ON p.id_client = c.id
    JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
    WHERE p.purchase_date >= @from AND p.purchase_date < DATEADD(DAY, 1, @to)
    GROUP BY c.full_name, c.discount_percent
) AS x;
INSERT #r (id, descr, expected, actual)
VALUES ('G7', N'Звіт №4 за 01.01-31.01.2025', N'(немає даних)', @a);
GO

/* ========================= Підсумок ========================= */

SELECT id     AS [Тест],
       descr  AS [Опис],
       expected AS [Очікувано],
       actual AS [Фактично],
       status AS [Результат]
FROM #r
ORDER BY seq;

SELECT status AS [Результат], COUNT(*) AS [Кількість]
FROM #r
GROUP BY status;
GO

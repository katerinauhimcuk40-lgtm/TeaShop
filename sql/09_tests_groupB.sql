/* =====================================================================
   09_tests_groupB.sql
   Перевірки групи B (клієнти) на рівні БД і збережених процедур.
   Не замінює перевірку у вікні TeaShop.App: тексти повідомлень і
   відображення таблиці перевіряються лише в інтерфейсі.

   Передумови: початковий стан даних (скрипти 01, 03, 06).
   Скрипт нічого не змінює: усі зміни виконуються в транзакціях і
   відкочуються. Результат: таблиця PASS / FAIL наприкінці.
   Запуск у SSMS: відкрити файл і натиснути Execute (F5).
   ===================================================================== */

USE TeaShop_Main;
GO
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#b') IS NOT NULL DROP TABLE #b;
CREATE TABLE #b (
    seq       INT IDENTITY(1,1),
    id        VARCHAR(8)     NOT NULL,
    descr     NVARCHAR(200)  NOT NULL,
    expected  NVARCHAR(400)  NOT NULL,
    actual    NVARCHAR(400)  NULL,
    status    AS (CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END)
);
GO

-- B1: клієнт зі знижкою 5 (результат: клієнтів з цим кодом | знижка)
DECLARE @a NVARCHAR(400), @id INT, @e INT;
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Тест Клієнт', @phone = N'+380509990001',
         @email = NULL, @discount_percent = 5, @id_client = @id OUTPUT;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.Client WHERE id = @id), N'|',
                    (SELECT discount_percent FROM dbo.LoyaltyCard WHERE id_client = @id));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B1', N'Додати клієнта зі знижкою 5 (клієнт | знижка)', N'1|5', @a);
GO

-- B2: клієнт без знижки (результат: клієнтів | карток)
DECLARE @a NVARCHAR(400), @id INT;
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Без Картки', @phone = N'+380509990002',
         @email = NULL, @discount_percent = NULL, @id_client = @id OUTPUT;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.Client WHERE id = @id), N'|',
                    (SELECT COUNT(*) FROM dbo.LoyaltyCard WHERE id_client = @id));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B2', N'Додати клієнта без знижки (клієнтів | карток)', N'1|0', @a);
GO

-- B3: дублікат телефону (помилка | кількість клієнтів не змінилась)
DECLARE @a NVARCHAR(400), @id INT;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Дубль Телефону', @phone = N'+380501110001',
         @email = NULL, @discount_percent = NULL, @id_client = @id OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Client));
END CATCH
INSERT #b (id, descr, expected, actual)
VALUES ('B3', N'Дублікат телефону (помилка | клієнтів)', N'2627|5', @a);
GO

-- B4: дублікат email
DECLARE @a NVARCHAR(400), @id INT;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Дубль Email', @phone = N'+380509990003',
         @email = N'olena.boiko@example.com', @discount_percent = NULL, @id_client = @id OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Client));
END CATCH
INSERT #b (id, descr, expected, actual)
VALUES ('B4', N'Дублікат email (помилка | клієнтів)', N'2601|5', @a);
GO

-- B5: знижка 101 (CHECK); клієнт теж не створюється (атомарність процедури)
DECLARE @a NVARCHAR(400), @id INT;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Знижка 101', @phone = N'+380509990005',
         @email = NULL, @discount_percent = 101, @id_client = @id OUTPUT;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Client));
END CATCH
INSERT #b (id, descr, expected, actual)
VALUES ('B5', N'Знижка 101 (помилка | клієнтів, запис не створено)', N'547|5', @a);
GO

-- B6: межі діапазону 0 і 100 допустимі (карток | сума знижок)
DECLARE @a NVARCHAR(400), @i1 INT, @i2 INT;
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Межа Нуль', @phone = N'+380509990003',
         @email = NULL, @discount_percent = 0, @id_client = @i1 OUTPUT;
    EXEC dbo.usp_AddClient @full_name = N'Межа Сто', @phone = N'+380509990004',
         @email = NULL, @discount_percent = 100, @id_client = @i2 OUTPUT;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.LoyaltyCard WHERE id_client IN (@i1, @i2)), N'|',
                    (SELECT SUM(CAST(discount_percent AS INT)) FROM dbo.LoyaltyCard WHERE id_client IN (@i1, @i2)));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B6', N'Знижки 0 і 100 допустимі (карток | сума знижок)', N'2|100', @a);
GO

-- B7: зміна ПІБ (нове ПІБ | телефон без змін)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dbo.Client SET full_name = N'Бойко Олена Змінена' WHERE id = 1;
    SET @a = CONCAT((SELECT full_name FROM dbo.Client WHERE id = 1), N'|',
                    (SELECT phone FROM dbo.Client WHERE id = 1));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B7', N'Змінити ПІБ клієнта (ПІБ | телефон)', N'Бойко Олена Змінена|+380501110001', @a);
GO

-- B8: видача й анулювання картки клієнту Коваль (карток після видачі | після анулювання)
DECLARE @a NVARCHAR(400), @after_issue INT, @after_cancel INT;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) VALUES (2, 5);
    SET @after_issue = (SELECT COUNT(*) FROM dbo.LoyaltyCard WHERE id_client = 2);
    DELETE FROM dbo.LoyaltyCard WHERE id_client = 2;
    SET @after_cancel = (SELECT COUNT(*) FROM dbo.LoyaltyCard WHERE id_client = 2);
    SET @a = CONCAT(@after_issue, N'|', @after_cancel);
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B8', N'Видати й анулювати картку (після видачі | після анулювання)', N'1|0', @a);
GO

-- B9: видалення клієнта з покупками (помилка | клієнт залишився)
DECLARE @a NVARCHAR(400);
BEGIN TRY
    EXEC dbo.usp_DeleteClient @id_client = 1;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Client WHERE id = 1));
END CATCH
INSERT #b (id, descr, expected, actual)
VALUES ('B9', N'Видалити клієнта Бойко (помилка | клієнт існує)', N'50020|1', @a);
GO

-- B10: видалення клієнта без залежностей (клієнтів | карток після видалення)
DECLARE @a NVARCHAR(400), @id INT;
BEGIN TRANSACTION;
BEGIN TRY
    EXEC dbo.usp_AddClient @full_name = N'Тест Клієнт', @phone = N'+380509990001',
         @email = NULL, @discount_percent = 5, @id_client = @id OUTPUT;
    EXEC dbo.usp_DeleteClient @id_client = @id;
    SET @a = CONCAT((SELECT COUNT(*) FROM dbo.Client WHERE id = @id), N'|',
                    (SELECT COUNT(*) FROM dbo.LoyaltyCard WHERE id_client = @id));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #b (id, descr, expected, actual)
VALUES ('B10', N'Видалити клієнта без залежностей (клієнтів | карток)', N'0|0', @a);
GO

-- Контроль: після всіх тестів стан даних початковий
DECLARE @a NVARCHAR(400);
SET @a = CONCAT(N'Client=', (SELECT COUNT(*) FROM dbo.Client),
                N';Card=', (SELECT COUNT(*) FROM dbo.LoyaltyCard));
INSERT #b (id, descr, expected, actual)
VALUES ('B-END', N'Стан даних після тестів початковий', N'Client=5;Card=3', @a);
GO

/* ========================= Підсумок ========================= */
SELECT id       AS [Тест],
       descr    AS [Опис],
       expected AS [Очікувано],
       actual   AS [Фактично],
       status   AS [Результат]
FROM #b
ORDER BY seq;

SELECT status AS [Результат], COUNT(*) AS [Кількість]
FROM #b
GROUP BY status;
GO

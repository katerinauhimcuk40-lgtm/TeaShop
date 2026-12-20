/* =====================================================================
   10_tests_groupC.sql
   Перевірки групи C (сорти чаю та довідники) на рівні БД.
   Не замінює перевірку у вікні TeaShop.App: тексти повідомлень і
   відображення таблиць перевіряються лише в інтерфейсі.

   Передумови: початковий стан даних (скрипти 01, 03).
   Скрипт нічого не змінює: усі зміни виконуються в транзакціях і
   відкочуються. Результат: таблиця PASS / FAIL наприкінці.
   Запуск у SSMS: відкрити файл і натиснути Execute (F5).
   ===================================================================== */

USE TeaShop_Main;
GO
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#c') IS NOT NULL DROP TABLE #c;
CREATE TABLE #c (
    seq       INT IDENTITY(1,1),
    id        VARCHAR(8)     NOT NULL,
    descr     NVARCHAR(200)  NOT NULL,
    expected  NVARCHAR(400)  NOT NULL,
    actual    NVARCHAR(400)  NULL,
    status    AS (CASE WHEN actual = expected THEN 'PASS' ELSE 'FAIL' END)
);
GO

-- C1: новий сорт (рядків | ціна | залишок)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock)
    VALUES (N'Тестовий', 3, N'Китай', 500, 10);
    SET @a = (SELECT CONCAT(COUNT(*), N'|', MAX(price), N'|', MAX(stock))
              FROM dbo.Tea WHERE name = N'Тестовий');
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C1', N'Додати сорт «Тестовий» (рядків | ціна | залишок)', N'1|500.00|10', @a);
GO

-- C2: ціна 0 (помилка CHECK | кількість сортів не змінилась)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock)
    VALUES (N'Нульова ціна', 3, N'Китай', 0, 10);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Tea));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C2', N'Сорт із ціною 0 (помилка | сортів)', N'547|7', @a);
GO

-- C3: залишок −1
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock)
    VALUES (N'Мінусовий залишок', 3, N'Китай', 100, -1);
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Tea));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C3', N'Сорт із залишком -1 (помилка | сортів)', N'547|7', @a);
GO

-- C4: прийняти товар: Ассам +10 одиниць (було 40)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    UPDATE dbo.Tea SET stock = stock + 10 WHERE id = 1;
    SET @a = CAST((SELECT stock FROM dbo.Tea WHERE id = 1) AS NVARCHAR(20));
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C4', N'Прийняти товар: залишок Ассам після +10 (було 40)', N'50', @a);
GO

-- C5: видалити сорт Сенча (є в покупках)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Tea WHERE id = 2;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Tea WHERE id = 2));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C5', N'Видалити сорт Сенча (помилка | сорт існує)', N'547|1', @a);
GO

-- C6: видалити вид чаю Улун (до нього належать сорти)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.TeaType WHERE id = 3;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.TeaType WHERE id = 3));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C6', N'Видалити вид чаю Улун (помилка | вид існує)', N'547|1', @a);
GO

-- C7: видалити працівника Іваненко (оформлювала покупки)
DECLARE @a NVARCHAR(400);
BEGIN TRANSACTION;
BEGIN TRY
    DELETE FROM dbo.Employee WHERE id = 1;
    SET @a = N'no error';
END TRY
BEGIN CATCH
    SET @a = CONCAT(ERROR_NUMBER(), N'|', (SELECT COUNT(*) FROM dbo.Employee WHERE id = 1));
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C7', N'Видалити працівника Іваненко (помилка | працівник існує)', N'547|1', @a);
GO

-- C8: додати вид чаю «Жовтий» і видалити його (після додавання | після видалення)
DECLARE @a NVARCHAR(400), @after_add INT, @after_delete INT;
BEGIN TRANSACTION;
BEGIN TRY
    INSERT INTO dbo.TeaType (name) VALUES (N'Жовтий');
    SET @after_add = (SELECT COUNT(*) FROM dbo.TeaType WHERE name = N'Жовтий');
    DELETE FROM dbo.TeaType WHERE name = N'Жовтий';
    SET @after_delete = (SELECT COUNT(*) FROM dbo.TeaType WHERE name = N'Жовтий');
    SET @a = CONCAT(@after_add, N'|', @after_delete);
END TRY
BEGIN CATCH
    SET @a = CONCAT(N'error ', ERROR_NUMBER());
END CATCH
IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
INSERT #c (id, descr, expected, actual)
VALUES ('C8', N'Додати й видалити вид чаю «Жовтий» (після додавання | після видалення)', N'1|0', @a);
GO

-- Контроль: після всіх тестів стан даних початковий
DECLARE @a NVARCHAR(400);
SET @a = CONCAT(N'TeaType=', (SELECT COUNT(*) FROM dbo.TeaType),
                N';Tea=', (SELECT COUNT(*) FROM dbo.Tea),
                N';Employee=', (SELECT COUNT(*) FROM dbo.Employee),
                N';Stock=', (SELECT SUM(stock) FROM dbo.Tea));
INSERT #c (id, descr, expected, actual)
VALUES ('C-END', N'Стан даних після тестів початковий', N'TeaType=5;Tea=7;Employee=4;Stock=255', @a);
GO

/* ========================= Підсумок ========================= */
SELECT id       AS [Тест],
       descr    AS [Опис],
       expected AS [Очікувано],
       actual   AS [Фактично],
       status   AS [Результат]
FROM #c
ORDER BY seq;

SELECT status AS [Результат], COUNT(*) AS [Кількість]
FROM #c
GROUP BY status;
GO

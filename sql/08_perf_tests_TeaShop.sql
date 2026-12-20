/* =====================================================================
   08_perf_tests_TeaShop.sql
   Тести групи H протоколу тестування: продуктивність звітів на
   10 000 покупок (вимога підрозділу 8.4).

   Що робить скрипт:
     1. додає в БД №2 (TeaShop_Reports) 10 000 згенерованих покупок
        (коди 1001-11000, по одній позиції);
     2. виконує чотири запити звітів зі скрипта 05 і вимірює час
        (запит виконується у тимчасову таблицю, тож вимірюється саме
        робота СУБД без виведення рядків на екран);
     3. видаляє згенеровані дані й перевіряє, що БД №2 повернулась
        до початкового стану;
     4. показує таблицю: час у мілісекундах і PASS/FAIL.

   Допустимий час задано змінною @limit_ms (3000 мс = 3 секунди).
   Передумови: виконано скрипти 02 і 04 (БД №2 з початковими даними).
   Запуск у SSMS: відкрити файл і натиснути Execute (F5).
   ===================================================================== */

USE TeaShop_Reports;
GO
SET NOCOUNT ON;
GO

IF OBJECT_ID(N'tempdb..#h') IS NOT NULL DROP TABLE #h;
CREATE TABLE #h (
    seq       INT IDENTITY(1,1),
    id        VARCHAR(8)    NOT NULL,
    descr     NVARCHAR(200) NOT NULL,
    rows_out  INT           NULL,
    ms        INT           NULL,
    limit_ms  INT           NOT NULL,
    status    AS (CASE WHEN ms IS NOT NULL AND ms <= limit_ms THEN 'PASS' ELSE 'FAIL' END)
);
GO

/* ---------- Підготовка: прибрати можливі залишки попереднього запуску ---------- */
DELETE FROM dbo.PurchaseItem WHERE id_purchase > 1000;
DELETE FROM dbo.Purchase     WHERE id > 1000;
GO

/* ---------- Генерація 10 000 покупок ---------- */
;WITH n AS (
    SELECT TOP (10000) CAST(ROW_NUMBER() OVER (ORDER BY (SELECT NULL)) AS INT) AS i
    FROM sys.all_objects AS a CROSS JOIN sys.all_objects AS b
)
INSERT INTO dbo.Purchase (id, id_client, purchase_date)
SELECT 1000 + i, 1 + (i % 5), DATEADD(MINUTE, i, '20261101')
FROM n;

INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price)
SELECT p.id, 1 + (p.id % 7), 1 + (p.id % 3), 100 + (p.id % 7) * 10
FROM dbo.Purchase AS p
WHERE p.id > 1000;
GO

-- Контроль обсягу: початкові 10 покупок + 10 000 згенерованих
INSERT #h (id, descr, rows_out, ms, limit_ms)
SELECT 'H0', N'Обсяг даних: покупок у БД №2 (очікується 10010)',
       (SELECT COUNT(*) FROM dbo.Purchase), 0, 0;
GO

/* ===================== Вимірювання звітів ===================== */

-- H1: Звіт №1
DECLARE @limit_ms INT = 3000, @t0 DATETIME2 = SYSDATETIME(), @rows INT;
IF OBJECT_ID(N'tempdb..#r1') IS NOT NULL DROP TABLE #r1;
SELECT
    c.full_name                          AS [Клієнт],
    ISNULL(s.sorts, N'немає')            AS [Куплені сорти],
    (SELECT COUNT(*) FROM dbo.Purchase AS p WHERE p.id_client = c.id) AS [Кількість покупок]
INTO #r1
FROM dbo.Client AS c
OUTER APPLY (
    SELECT STRING_AGG(x.name, N', ') WITHIN GROUP (ORDER BY x.name) AS sorts
    FROM (
        SELECT DISTINCT t.name
        FROM dbo.Purchase     AS p
        JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
        JOIN dbo.Tea          AS t  ON t.id = pi.id_tea
        WHERE p.id_client = c.id
    ) AS x
) AS s;
SET @rows = @@ROWCOUNT;
INSERT #h (id, descr, rows_out, ms, limit_ms)
VALUES ('H1', N'Звіт №1 на 10 000 покупок', @rows, DATEDIFF(MILLISECOND, @t0, SYSDATETIME()), @limit_ms);
GO

-- H2: Звіт №2
DECLARE @limit_ms INT = 3000, @t0 DATETIME2 = SYSDATETIME(), @rows INT;
IF OBJECT_ID(N'tempdb..#r2') IS NOT NULL DROP TABLE #r2;
SELECT
    t.name AS [Сорт], tt.name AS [Вид чаю], SUM(pi.quantity) AS [Продано (од.)]
INTO #r2
FROM dbo.Tea          AS t
JOIN dbo.TeaType      AS tt ON tt.id = t.id_type
JOIN dbo.PurchaseItem AS pi ON pi.id_tea = t.id
GROUP BY t.name, tt.name;
SET @rows = @@ROWCOUNT;
INSERT #h (id, descr, rows_out, ms, limit_ms)
VALUES ('H2', N'Звіт №2 на 10 000 покупок', @rows, DATEDIFF(MILLISECOND, @t0, SYSDATETIME()), @limit_ms);
GO

-- H3: Звіт №3
DECLARE @limit_ms INT = 3000, @t0 DATETIME2 = SYSDATETIME(), @rows INT;
IF OBJECT_ID(N'tempdb..#r3') IS NOT NULL DROP TABLE #r3;
SELECT
    ts.title AS [Дегустація],
    CONVERT(NVARCHAR(10), ts.tasting_date, 104) AS [Дата],
    ISNULL(s.sorts, N'') AS [Сорти чаю],
    ISNULL(p.participants, N'') AS [Учасники],
    ISNULL(p.cnt, 0) AS [Кількість учасників]
INTO #r3
FROM dbo.Tasting AS ts
OUTER APPLY (
    SELECT STRING_AGG(t.name, N', ') WITHIN GROUP (ORDER BY t.name) AS sorts
    FROM dbo.Tasting_Tea AS tt
    JOIN dbo.Tea AS t ON t.id = tt.id_tea
    WHERE tt.id_tasting = ts.id
) AS s
OUTER APPLY (
    SELECT STRING_AGG(c.full_name, N', ') WITHIN GROUP (ORDER BY c.full_name) AS participants,
           COUNT(*) AS cnt
    FROM dbo.Client_Tasting AS ct
    JOIN dbo.Client AS c ON c.id = ct.id_client
    WHERE ct.id_tasting = ts.id
) AS p;
SET @rows = @@ROWCOUNT;
INSERT #h (id, descr, rows_out, ms, limit_ms)
VALUES ('H3', N'Звіт №3 на 10 000 покупок', @rows, DATEDIFF(MILLISECOND, @t0, SYSDATETIME()), @limit_ms);
GO

-- H4: Звіт №4 за листопад 2026
DECLARE @limit_ms INT = 3000, @t0 DATETIME2 = SYSDATETIME(), @rows INT;
DECLARE @date_from DATE = '20261101', @date_to DATE = '20261130';
IF OBJECT_ID(N'tempdb..#r4') IS NOT NULL DROP TABLE #r4;
SELECT
    c.full_name AS [Клієнт],
    COUNT(DISTINCT p.id) AS [Покупок],
    SUM(pi.quantity * pi.unit_price) AS [Сума без знижки],
    c.discount_percent AS [Знижка, %],
    CAST(ROUND(SUM(pi.quantity * pi.unit_price) * (100 - c.discount_percent) / 100.0, 2) AS DECIMAL(12,2)) AS [До сплати]
INTO #r4
FROM dbo.Client       AS c
JOIN dbo.Purchase     AS p  ON p.id_client = c.id
JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
WHERE p.purchase_date >= @date_from
  AND p.purchase_date <  DATEADD(DAY, 1, @date_to)
GROUP BY c.full_name, c.discount_percent;
SET @rows = @@ROWCOUNT;
INSERT #h (id, descr, rows_out, ms, limit_ms)
VALUES ('H4', N'Звіт №4 за листопад 2026 на 10 000 покупок', @rows, DATEDIFF(MILLISECOND, @t0, SYSDATETIME()), @limit_ms);
GO

/* ---------- Очищення згенерованих даних ---------- */
DELETE FROM dbo.PurchaseItem WHERE id_purchase > 1000;
DELETE FROM dbo.Purchase     WHERE id > 1000;
GO

-- Контроль: БД №2 повернулась до початкового стану (10 покупок, 12 позицій)
INSERT #h (id, descr, rows_out, ms, limit_ms)
SELECT 'H5', N'Після очищення: покупок | позицій (очікується 10 | 12)',
       (SELECT COUNT(*) FROM dbo.Purchase) * 1000 + (SELECT COUNT(*) FROM dbo.PurchaseItem), 0, 0;
GO

/* ========================= Підсумок ========================= */
SELECT id       AS [Тест],
       descr    AS [Опис],
       rows_out AS [Рядків у результаті],
       ms       AS [Час, мс],
       CASE WHEN id IN ('H0','H5') THEN N'-' ELSE CAST(limit_ms AS NVARCHAR(10)) END AS [Ліміт, мс],
       CASE WHEN id = 'H0' THEN CASE WHEN rows_out = 10010 THEN 'OK' ELSE 'ПОМИЛКА' END
            WHEN id = 'H5' THEN CASE WHEN rows_out = 10012 THEN 'OK' ELSE 'ПОМИЛКА' END
            ELSE status END AS [Результат]
FROM #h
ORDER BY seq;
GO

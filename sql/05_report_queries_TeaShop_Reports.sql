
USE TeaShop_Reports;
GO

SELECT
    c.full_name                          AS [Клієнт],
    ISNULL(s.sorts, N'немає')            AS [Куплені сорти],
    (SELECT COUNT(*)
       FROM dbo.Purchase AS p
      WHERE p.id_client = c.id)          AS [Кількість покупок]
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
) AS s
ORDER BY c.full_name;
GO

SELECT
    t.name                AS [Сорт],
    tt.name               AS [Вид чаю],
    SUM(pi.quantity)      AS [Продано (од.)]
FROM dbo.Tea          AS t
JOIN dbo.TeaType      AS tt ON tt.id = t.id_type
JOIN dbo.PurchaseItem AS pi ON pi.id_tea = t.id
GROUP BY t.id, t.name, tt.name
ORDER BY SUM(pi.quantity) DESC, t.name;
GO

SELECT
    ts.title                                           AS [Дегустація],
    CONVERT(NVARCHAR(10), ts.tasting_date, 104)        AS [Дата],
    ISNULL(s.sorts, N'')                               AS [Сорти чаю],
    ISNULL(p.participants, N'')                        AS [Учасники],
    ISNULL(p.cnt, 0)                                   AS [Кількість учасників]
FROM dbo.Tasting AS ts
OUTER APPLY (
    SELECT STRING_AGG(t.name, N', ') WITHIN GROUP (ORDER BY t.name) AS sorts
    FROM dbo.Tasting_Tea AS tt
    JOIN dbo.Tea         AS t ON t.id = tt.id_tea
    WHERE tt.id_tasting = ts.id
) AS s
OUTER APPLY (
    SELECT STRING_AGG(c.full_name, N', ') WITHIN GROUP (ORDER BY c.full_name) AS participants,
           COUNT(*) AS cnt
    FROM dbo.Client_Tasting AS ct
    JOIN dbo.Client         AS c ON c.id = ct.id_client
    WHERE ct.id_tasting = ts.id
) AS p
ORDER BY ts.tasting_date;
GO

DECLARE @date_from DATE = '20261101';
DECLARE @date_to   DATE = '20261130';

SELECT
    c.full_name                                         AS [Клієнт],
    COUNT(DISTINCT p.id)                                AS [Покупок],
    SUM(pi.quantity * pi.unit_price)                    AS [Сума без знижки],
    c.discount_percent                                  AS [Знижка, %],
    CAST(ROUND(SUM(pi.quantity * pi.unit_price)
               * (100 - c.discount_percent) / 100.0, 2) AS DECIMAL(10,2)) AS [До сплати]
FROM dbo.Client       AS c
JOIN dbo.Purchase     AS p  ON p.id_client = c.id
JOIN dbo.PurchaseItem AS pi ON pi.id_purchase = p.id
WHERE p.purchase_date >= @date_from
  AND p.purchase_date <  DATEADD(DAY, 1, @date_to)   -- включно з останнім днем
GROUP BY c.id, c.full_name, c.discount_percent
ORDER BY c.full_name;
GO

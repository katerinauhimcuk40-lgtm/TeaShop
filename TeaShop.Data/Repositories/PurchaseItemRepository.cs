using System;
using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>
    /// CRUD для таблиці PurchaseItem (позиції покупок; складений ключ id_purchase + id_tea).
    /// Усі зміни позицій узгоджені зі складом і виконуються в одній транзакції:
    /// додавання й збільшення кількості списують товар, видалення й зменшення повертають його.
    /// Ціна позиції фіксується на момент додавання й надалі не змінюється.
    /// </summary>
    public class PurchaseItemRepository
    {
        private readonly string _cs;
        public PurchaseItemRepository(string connectionString) { _cs = connectionString; }

        private const string SelectSql =
            "SELECT pi.id_purchase, pi.id_tea, t.name, pi.quantity, pi.unit_price " +
            "FROM dbo.PurchaseItem AS pi JOIN dbo.Tea AS t ON t.id = pi.id_tea ";

        private static PurchaseItem Map(SqlDataReader r) => new PurchaseItem
        {
            IdPurchase = r.GetInt32(0),
            IdTea = r.GetInt32(1),
            TeaName = r.GetString(2),
            Quantity = r.GetInt32(3),
            UnitPrice = r.GetDecimal(4)
        };

        /// <summary>
        /// Додає позицію до наявної покупки: ціна береться з прайсу, залишок на складі зменшується.
        /// Помилки: UnknownTea (сорту немає), InsufficientStock, DuplicateValue (сорт уже є в покупці),
        /// ForeignKeyViolation (покупки немає), ConstraintViolation (кількість не більша за 0).
        /// </summary>
        public void Add(int idPurchase, int idTea, int quantity)
        {
            const string sql = @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @stock INT;
SET @stock = (SELECT stock FROM dbo.Tea WITH (UPDLOCK, HOLDLOCK) WHERE id = @t);
IF @stock IS NULL THROW 50002, N'У списку є невідомий сорт чаю.', 1;
IF @stock < @q   THROW 50003, N'Недостатньо товару на складі.', 1;
INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price)
SELECT @p, @t, @q, price FROM dbo.Tea WHERE id = @t;
UPDATE dbo.Tea SET stock = stock - @q WHERE id = @t;
COMMIT TRANSACTION;";
            SqlExec.NonQuery(_cs, sql, p =>
            {
                p.AddWithValue("@p", idPurchase);
                p.AddWithValue("@t", idTea);
                p.AddWithValue("@q", quantity);
            });
        }

        public PurchaseItem? GetById(int idPurchase, int idTea) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE pi.id_purchase = @p AND pi.id_tea = @t", Map,
                p => { p.AddWithValue("@p", idPurchase); p.AddWithValue("@t", idTea); });

        /// <summary>Усі позиції всіх покупок.</summary>
        public List<PurchaseItem> GetAll() =>
            SqlExec.Query(_cs, SelectSql + "ORDER BY pi.id_purchase, t.name", Map);

        /// <summary>Позиції однієї покупки за алфавітом сортів.</summary>
        public List<PurchaseItem> GetByPurchase(int idPurchase) =>
            SqlExec.Query(_cs, SelectSql + "WHERE pi.id_purchase = @p ORDER BY t.name", Map,
                p => p.AddWithValue("@p", idPurchase));

        /// <summary>
        /// Змінює кількість у позиції й відповідно коригує залишок на складі. Ціна не змінюється.
        /// Повертає false, якщо такої позиції немає. Помилки: InsufficientStock, ConstraintViolation (кількість не більша за 0).
        /// </summary>
        public bool UpdateQuantity(int idPurchase, int idTea, int quantity)
        {
            const string sql = @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @old INT;
SET @old = (SELECT quantity FROM dbo.PurchaseItem WITH (UPDLOCK, HOLDLOCK)
            WHERE id_purchase = @p AND id_tea = @t);
IF @old IS NULL BEGIN ROLLBACK TRANSACTION; SELECT 0; RETURN; END
DECLARE @stock INT;
SET @stock = (SELECT stock FROM dbo.Tea WITH (UPDLOCK, HOLDLOCK) WHERE id = @t);
IF @stock + @old - @q < 0 THROW 50003, N'Недостатньо товару на складі.', 1;
UPDATE dbo.Tea SET stock = stock + @old - @q WHERE id = @t;
UPDATE dbo.PurchaseItem SET quantity = @q WHERE id_purchase = @p AND id_tea = @t;
COMMIT TRANSACTION;
SELECT 1;";
            object? res = SqlExec.Scalar(_cs, sql, p =>
            {
                p.AddWithValue("@p", idPurchase);
                p.AddWithValue("@t", idTea);
                p.AddWithValue("@q", quantity);
            });
            return Convert.ToInt32(res) > 0;
        }

        /// <summary>
        /// Видаляє позицію й повертає товар на склад. Останню позицію покупки видалити не можна
        /// (помилка EmptyPurchase): для цього видаліть покупку цілком. Повертає false, якщо позиції немає.
        /// </summary>
        public bool Delete(int idPurchase, int idTea)
        {
            const string sql = @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
DECLARE @old INT;
SET @old = (SELECT quantity FROM dbo.PurchaseItem WITH (UPDLOCK, HOLDLOCK)
            WHERE id_purchase = @p AND id_tea = @t);
IF @old IS NULL BEGIN ROLLBACK TRANSACTION; SELECT 0; RETURN; END
IF (SELECT COUNT(*) FROM dbo.PurchaseItem WHERE id_purchase = @p) = 1
    THROW 50001, N'Не можна видалити останню позицію покупки: видаліть покупку повністю.', 1;
UPDATE dbo.Tea SET stock = stock + @old WHERE id = @t;
DELETE FROM dbo.PurchaseItem WHERE id_purchase = @p AND id_tea = @t;
COMMIT TRANSACTION;
SELECT 1;";
            object? res = SqlExec.Scalar(_cs, sql, p =>
            {
                p.AddWithValue("@p", idPurchase);
                p.AddWithValue("@t", idTea);
            });
            return Convert.ToInt32(res) > 0;
        }
    }
}

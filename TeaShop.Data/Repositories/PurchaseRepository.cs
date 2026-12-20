using System;
using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>
    /// Покупки та їхні позиції (таблиці Purchase і PurchaseItem). Створення покупки виконує
    /// stored procedure usp_AddPurchase: запис у дві повʼязані таблиці й зменшення залишку в одній транзакції.
    /// Заголовок покупки можна виправити (Update); видалення покупки (Delete) повертає товар на склад.
    /// Окремими позиціями керує PurchaseItemRepository.
    /// </summary>
    public class PurchaseRepository
    {
        private readonly string _cs;
        public PurchaseRepository(string connectionString) { _cs = connectionString; }

        private const string HeaderSql =
            "SELECT p.id, p.id_client, c.full_name, p.id_employee, e.full_name, p.purchase_date " +
            "FROM dbo.Purchase AS p " +
            "JOIN dbo.Client AS c ON c.id = p.id_client " +
            "JOIN dbo.Employee AS e ON e.id = p.id_employee ";

        private static Purchase MapHeader(SqlDataReader r) => new Purchase
        {
            Id = r.GetInt32(0),
            IdClient = r.GetInt32(1),
            ClientName = r.GetString(2),
            IdEmployee = r.GetInt32(3),
            EmployeeName = r.GetString(4),
            PurchaseDate = r.GetDateTime(5)
        };

        /// <summary>
        /// Створює покупку з позиціями через usp_AddPurchase. Ціна кожної позиції береться з прайсу на момент продажу.
        /// Помилки: EmptyPurchase, UnknownTea, InsufficientStock, ForeignKeyViolation (немає клієнта чи працівника).
        /// </summary>
        /// <returns>Код нової покупки.</returns>
        public int Create(int idClient, int idEmployee, IEnumerable<PurchaseLine> lines)
        {
            // Один сорт не може повторюватись у покупці: обʼєднуємо однакові рядки
            var merged = new SortedDictionary<int, int>();
            foreach (var l in lines)
            {
                merged.TryGetValue(l.IdTea, out int q);
                merged[l.IdTea] = q + l.Quantity;
            }

            var table = new DataTable();
            table.Columns.Add("id_tea", typeof(int));
            table.Columns.Add("quantity", typeof(int));
            foreach (var kv in merged) table.Rows.Add(kv.Key, kv.Value);

            var outId = new SqlParameter("@id_purchase", SqlDbType.Int) { Direction = ParameterDirection.Output };
            SqlExec.NonQuery(_cs, "dbo.usp_AddPurchase", p =>
            {
                p.AddWithValue("@id_client", idClient);
                p.AddWithValue("@id_employee", idEmployee);
                p.Add(new SqlParameter("@items", SqlDbType.Structured)
                {
                    TypeName = "dbo.PurchaseItemList",
                    Value = table
                });
                p.Add(outId);
            }, CommandType.StoredProcedure);
            return (int)outId.Value;
        }

        /// <summary>Повертає покупку разом з позиціями або null.</summary>
        public Purchase? GetById(int id)
        {
            var purchase = SqlExec.QuerySingle(_cs, HeaderSql + "WHERE p.id = @id", MapHeader,
                p => p.AddWithValue("@id", id));
            if (purchase != null) purchase.Items = GetItems(id);
            return purchase;
        }

        /// <summary>Усі покупки (без позицій), нові першими.</summary>
        public List<Purchase> GetAll() =>
            SqlExec.Query(_cs, HeaderSql + "ORDER BY p.purchase_date DESC", MapHeader);

        /// <summary>Покупки клієнта разом з позиціями.</summary>
        public List<Purchase> GetByClient(int idClient)
        {
            var list = SqlExec.Query(_cs, HeaderSql + "WHERE p.id_client = @c ORDER BY p.purchase_date DESC",
                MapHeader, p => p.AddWithValue("@c", idClient));
            foreach (var p in list) p.Items = GetItems(p.Id);
            return list;
        }

        /// <summary>Позиції покупки.</summary>
        public List<PurchaseItem> GetItems(int idPurchase) =>
            SqlExec.Query(_cs,
                "SELECT pi.id_purchase, pi.id_tea, t.name, pi.quantity, pi.unit_price " +
                "FROM dbo.PurchaseItem AS pi JOIN dbo.Tea AS t ON t.id = pi.id_tea " +
                "WHERE pi.id_purchase = @id ORDER BY t.name",
                r => new PurchaseItem
                {
                    IdPurchase = r.GetInt32(0),
                    IdTea = r.GetInt32(1),
                    TeaName = r.GetString(2),
                    Quantity = r.GetInt32(3),
                    UnitPrice = r.GetDecimal(4)
                },
                p => p.AddWithValue("@id", idPurchase));

        /// <summary>
        /// Виправляє заголовок покупки: клієнта, працівника, дату й час. Позиції не змінюються.
        /// Помилка ForeignKeyViolation, якщо клієнта чи працівника не існує.
        /// </summary>
        public bool Update(int id, int idClient, int idEmployee, DateTime purchaseDate) =>
            SqlExec.NonQuery(_cs,
                "UPDATE dbo.Purchase SET id_client=@c, id_employee=@e, purchase_date=@d WHERE id=@id",
                p =>
                {
                    p.AddWithValue("@c", idClient);
                    p.AddWithValue("@e", idEmployee);
                    p.AddWithValue("@d", purchaseDate);
                    p.AddWithValue("@id", id);
                }) > 0;

        /// <summary>
        /// Видаляє покупку разом з позиціями (ON DELETE CASCADE) і повертає товар на склад.
        /// Обидві дії виконуються в одній транзакції. Повертає false, якщо покупки не існує.
        /// </summary>
        public bool Delete(int id)
        {
            const string sql = @"
SET XACT_ABORT ON;
BEGIN TRANSACTION;
UPDATE t SET t.stock = t.stock + pi.quantity
FROM dbo.Tea AS t
JOIN dbo.PurchaseItem AS pi ON pi.id_tea = t.id
WHERE pi.id_purchase = @id;
DELETE FROM dbo.Purchase WHERE id = @id;
DECLARE @n INT;
SET @n = @@ROWCOUNT;
COMMIT TRANSACTION;
SELECT @n;";
            object? n = SqlExec.Scalar(_cs, sql, p => p.AddWithValue("@id", id));
            return Convert.ToInt32(n) > 0;
        }
    }
}

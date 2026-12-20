using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>CRUD для таблиці LoyaltyCard (картки лояльності, зв'язок 1:1 з клієнтом).</summary>
    public class LoyaltyCardRepository
    {
        private readonly string _cs;
        public LoyaltyCardRepository(string connectionString) { _cs = connectionString; }

        private static LoyaltyCard Map(SqlDataReader r) => new LoyaltyCard
        {
            Id = r.GetInt32(0),
            IdClient = r.GetInt32(1),
            DiscountPercent = r.GetByte(2),
            IssuedAt = r.GetDateTime(3)
        };

        private const string SelectSql = "SELECT id, id_client, discount_percent, issued_at FROM dbo.LoyaltyCard ";

        /// <summary>Видає картку наявному клієнту. Якщо картка вже є, кидає DuplicateValue.</summary>
        public int Create(int idClient, byte discountPercent) =>
            (int)SqlExec.Scalar(_cs,
                "INSERT INTO dbo.LoyaltyCard (id_client, discount_percent) OUTPUT INSERTED.id VALUES (@c, @d)",
                p => { p.AddWithValue("@c", idClient); p.AddWithValue("@d", discountPercent); })!;

        public LoyaltyCard? GetById(int id) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE id=@id", Map, p => p.AddWithValue("@id", id));

        public LoyaltyCard? GetByClient(int idClient) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE id_client=@c", Map, p => p.AddWithValue("@c", idClient));

        public List<LoyaltyCard> GetAll() => SqlExec.Query(_cs, SelectSql + "ORDER BY id", Map);

        /// <summary>Змінює відсоток знижки (0-100).</summary>
        public bool UpdateDiscount(int id, byte discountPercent) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.LoyaltyCard SET discount_percent=@d WHERE id=@id",
                p => { p.AddWithValue("@d", discountPercent); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Анулює (видаляє) картку.</summary>
        public bool Delete(int id) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.LoyaltyCard WHERE id=@id", p => p.AddWithValue("@id", id)) > 0;
    }
}

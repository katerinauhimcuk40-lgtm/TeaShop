using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>
    /// CRUD для таблиці Client. Створення (разом із карткою лояльності) і видалення
    /// виконуються stored procedures usp_AddClient та usp_DeleteClient.
    /// </summary>
    public class ClientRepository
    {
        private readonly string _cs;
        public ClientRepository(string connectionString) { _cs = connectionString; }

        private const string SelectSql =
            "SELECT c.id, c.full_name, c.phone, c.email, c.registered_at, lc.discount_percent " +
            "FROM dbo.Client AS c LEFT JOIN dbo.LoyaltyCard AS lc ON lc.id_client = c.id ";

        private static Client Map(SqlDataReader r) => new Client
        {
            Id = r.GetInt32(0),
            FullName = r.GetString(1),
            Phone = r.GetString(2),
            Email = r.IsDBNull(3) ? null : r.GetString(3),
            RegisteredAt = r.GetDateTime(4),
            DiscountPercent = r.IsDBNull(5) ? (byte?)null : r.GetByte(5)
        };

        /// <summary>
        /// Реєструє клієнта через usp_AddClient. Якщо <paramref name="discountPercent"/> вказано,
        /// одночасно створюється картка лояльності (обидва записи в одній транзакції).
        /// </summary>
        /// <returns>Код нового клієнта.</returns>
        public int Create(string fullName, string phone, string? email = null, byte? discountPercent = null)
        {
            var outId = new SqlParameter("@id_client", SqlDbType.Int) { Direction = ParameterDirection.Output };
            SqlExec.NonQuery(_cs, "dbo.usp_AddClient", p =>
            {
                p.AddWithValue("@full_name", fullName);
                p.AddWithValue("@phone", phone);
                p.AddWithValue("@email", SqlExec.DbVal(email));
                p.AddWithValue("@discount_percent", discountPercent.HasValue ? (object)discountPercent.Value : System.DBNull.Value);
                p.Add(outId);
            }, CommandType.StoredProcedure);
            return (int)outId.Value;
        }

        public Client? GetById(int id) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE c.id = @id", Map, p => p.AddWithValue("@id", id));

        public Client? GetByPhone(string phone) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE c.phone = @ph", Map, p => p.AddWithValue("@ph", phone));

        public List<Client> GetAll() =>
            SqlExec.Query(_cs, SelectSql + "ORDER BY c.full_name", Map);

        /// <summary>Змінює контактні дані клієнта (ПІБ, телефон, email).</summary>
        public bool Update(int id, string fullName, string phone, string? email) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.Client SET full_name=@n, phone=@ph, email=@e WHERE id=@id",
                p =>
                {
                    p.AddWithValue("@n", fullName);
                    p.AddWithValue("@ph", phone);
                    p.AddWithValue("@e", SqlExec.DbVal(email));
                    p.AddWithValue("@id", id);
                }) > 0;

        /// <summary>
        /// Видаляє клієнта разом з карткою лояльності через usp_DeleteClient.
        /// Помилки: ClientHasRelatedData (є покупки чи записи на дегустації), ClientNotFound.
        /// </summary>
        public void Delete(int id) =>
            SqlExec.NonQuery(_cs, "dbo.usp_DeleteClient",
                p => p.AddWithValue("@id_client", id), CommandType.StoredProcedure);
    }
}

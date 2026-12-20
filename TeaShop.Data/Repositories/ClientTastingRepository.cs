using System.Collections.Generic;
using System.Data;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>Таблиця Client_Tasting (M:N): запис клієнтів на дегустації.</summary>
    public class ClientTastingRepository
    {
        private readonly string _cs;
        public ClientTastingRepository(string connectionString) { _cs = connectionString; }

        /// <summary>
        /// Записує клієнта на дегустацію через usp_SignUpForTasting.
        /// Помилка AlreadySignedUp, якщо клієнт уже записаний.
        /// </summary>
        public void SignUp(int idClient, int idTasting) =>
            SqlExec.NonQuery(_cs, "dbo.usp_SignUpForTasting",
                p => { p.AddWithValue("@id_client", idClient); p.AddWithValue("@id_tasting", idTasting); },
                CommandType.StoredProcedure);

        /// <summary>Скасовує запис клієнта на дегустацію.</summary>
        public bool Cancel(int idClient, int idTasting) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.Client_Tasting WHERE id_client=@c AND id_tasting=@t",
                p => { p.AddWithValue("@c", idClient); p.AddWithValue("@t", idTasting); }) > 0;

        /// <summary>Учасники дегустації за алфавітом.</summary>
        public List<Client> GetParticipants(int idTasting) =>
            SqlExec.Query(_cs,
                "SELECT c.id, c.full_name, c.phone, c.email, c.registered_at " +
                "FROM dbo.Client_Tasting AS ct JOIN dbo.Client AS c ON c.id = ct.id_client " +
                "WHERE ct.id_tasting = @t ORDER BY c.full_name",
                r => new Client
                {
                    Id = r.GetInt32(0), FullName = r.GetString(1), Phone = r.GetString(2),
                    Email = r.IsDBNull(3) ? null : r.GetString(3), RegisteredAt = r.GetDateTime(4)
                },
                p => p.AddWithValue("@t", idTasting));

        /// <summary>Дегустації, на які записаний клієнт, за датою.</summary>
        public List<Tasting> GetByClient(int idClient) =>
            SqlExec.Query(_cs,
                "SELECT t.id, t.title, t.tasting_date, t.id_employee, e.full_name " +
                "FROM dbo.Client_Tasting AS ct " +
                "JOIN dbo.Tasting AS t ON t.id = ct.id_tasting " +
                "JOIN dbo.Employee AS e ON e.id = t.id_employee " +
                "WHERE ct.id_client = @c ORDER BY t.tasting_date",
                r => new Tasting
                {
                    Id = r.GetInt32(0), Title = r.GetString(1), TastingDate = r.GetDateTime(2),
                    IdEmployee = r.GetInt32(3), EmployeeName = r.GetString(4)
                },
                p => p.AddWithValue("@c", idClient));
    }
}

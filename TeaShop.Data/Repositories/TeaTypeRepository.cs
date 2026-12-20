using System.Collections.Generic;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>CRUD для таблиці TeaType (види чаю).</summary>
    public class TeaTypeRepository
    {
        private readonly string _cs;
        public TeaTypeRepository(string connectionString) { _cs = connectionString; }

        private static TeaType Map(Microsoft.Data.SqlClient.SqlDataReader r) =>
            new TeaType { Id = r.GetInt32(0), Name = r.GetString(1) };

        /// <summary>Додає вид чаю, повертає його код.</summary>
        public int Create(string name) =>
            (int)SqlExec.Scalar(_cs,
                "INSERT INTO dbo.TeaType (name) OUTPUT INSERTED.id VALUES (@n)",
                p => p.AddWithValue("@n", name))!;

        public TeaType? GetById(int id) =>
            SqlExec.QuerySingle(_cs, "SELECT id, name FROM dbo.TeaType WHERE id = @id", Map,
                p => p.AddWithValue("@id", id));

        public List<TeaType> GetAll() =>
            SqlExec.Query(_cs, "SELECT id, name FROM dbo.TeaType ORDER BY name", Map);

        /// <summary>Змінює назву виду чаю. Повертає false, якщо запису немає.</summary>
        public bool Update(int id, string name) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.TeaType SET name = @n WHERE id = @id",
                p => { p.AddWithValue("@n", name); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Видаляє вид чаю. Якщо є сорти цього виду, кидає TeaShopException(ForeignKeyViolation).</summary>
        public bool Delete(int id) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.TeaType WHERE id = @id",
                p => p.AddWithValue("@id", id)) > 0;
    }
}

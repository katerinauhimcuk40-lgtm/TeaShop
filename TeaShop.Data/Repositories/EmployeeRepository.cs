using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>CRUD для таблиці Employee (працівники).</summary>
    public class EmployeeRepository
    {
        private readonly string _cs;
        public EmployeeRepository(string connectionString) { _cs = connectionString; }

        private static Employee Map(SqlDataReader r) =>
            new Employee { Id = r.GetInt32(0), FullName = r.GetString(1), Position = r.GetString(2) };

        public int Create(string fullName, string position) =>
            (int)SqlExec.Scalar(_cs,
                "INSERT INTO dbo.Employee (full_name, position) OUTPUT INSERTED.id VALUES (@n, @p)",
                p => { p.AddWithValue("@n", fullName); p.AddWithValue("@p", position); })!;

        public Employee? GetById(int id) =>
            SqlExec.QuerySingle(_cs, "SELECT id, full_name, position FROM dbo.Employee WHERE id=@id", Map,
                p => p.AddWithValue("@id", id));

        public List<Employee> GetAll() =>
            SqlExec.Query(_cs, "SELECT id, full_name, position FROM dbo.Employee ORDER BY full_name", Map);

        /// <summary>Змінює ПІБ і посаду працівника.</summary>
        public bool Update(int id, string fullName, string position) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.Employee SET full_name=@n, position=@p WHERE id=@id",
                p => { p.AddWithValue("@n", fullName); p.AddWithValue("@p", position); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Видаляє працівника. Якщо він оформлював покупки чи вів дегустації, кидає ForeignKeyViolation.</summary>
        public bool Delete(int id) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.Employee WHERE id=@id", p => p.AddWithValue("@id", id)) > 0;
    }
}

using System;
using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>CRUD для таблиці Tasting (дегустації).</summary>
    public class TastingRepository
    {
        private readonly string _cs;
        public TastingRepository(string connectionString) { _cs = connectionString; }

        private const string SelectSql =
            "SELECT t.id, t.title, t.tasting_date, t.id_employee, e.full_name " +
            "FROM dbo.Tasting AS t JOIN dbo.Employee AS e ON e.id = t.id_employee ";

        private static Tasting Map(SqlDataReader r) => new Tasting
        {
            Id = r.GetInt32(0),
            Title = r.GetString(1),
            TastingDate = r.GetDateTime(2),
            IdEmployee = r.GetInt32(3),
            EmployeeName = r.GetString(4)
        };

        public int Create(string title, DateTime tastingDate, int idEmployee) =>
            (int)SqlExec.Scalar(_cs,
                "INSERT INTO dbo.Tasting (title, tasting_date, id_employee) OUTPUT INSERTED.id VALUES (@t, @d, @e)",
                p => { p.AddWithValue("@t", title); p.AddWithValue("@d", tastingDate); p.AddWithValue("@e", idEmployee); })!;

        public Tasting? GetById(int id) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE t.id = @id", Map, p => p.AddWithValue("@id", id));

        public List<Tasting> GetAll() =>
            SqlExec.Query(_cs, SelectSql + "ORDER BY t.tasting_date", Map);

        /// <summary>Змінює дату й час дегустації.</summary>
        public bool UpdateDate(int id, DateTime tastingDate) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.Tasting SET tasting_date=@d WHERE id=@id",
                p => { p.AddWithValue("@d", tastingDate); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Повне оновлення дегустації (назва, дата, відповідальний).</summary>
        public bool Update(Tasting t) =>
            SqlExec.NonQuery(_cs,
                "UPDATE dbo.Tasting SET title=@t, tasting_date=@d, id_employee=@e WHERE id=@id",
                p =>
                {
                    p.AddWithValue("@t", t.Title);
                    p.AddWithValue("@d", t.TastingDate);
                    p.AddWithValue("@e", t.IdEmployee);
                    p.AddWithValue("@id", t.Id);
                }) > 0;

        /// <summary>Видаляє дегустацію; звʼязки з сортами й записи клієнтів видаляються каскадно (ON DELETE CASCADE).</summary>
        public bool Delete(int id) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.Tasting WHERE id=@id", p => p.AddWithValue("@id", id)) > 0;
    }
}

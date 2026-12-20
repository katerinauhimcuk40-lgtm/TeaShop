using System.Collections.Generic;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>Таблиця Tasting_Tea (M:N): сорти чаю, які пробують на дегустації.</summary>
    public class TastingTeaRepository
    {
        private readonly string _cs;
        public TastingTeaRepository(string connectionString) { _cs = connectionString; }

        /// <summary>Додає сорт до дегустації. Повторне додавання кидає DuplicateValue.</summary>
        public void Add(int idTasting, int idTea) =>
            SqlExec.NonQuery(_cs, "INSERT INTO dbo.Tasting_Tea (id_tasting, id_tea) VALUES (@d, @t)",
                p => { p.AddWithValue("@d", idTasting); p.AddWithValue("@t", idTea); });

        /// <summary>Прибирає сорт із дегустації.</summary>
        public bool Remove(int idTasting, int idTea) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.Tasting_Tea WHERE id_tasting=@d AND id_tea=@t",
                p => { p.AddWithValue("@d", idTasting); p.AddWithValue("@t", idTea); }) > 0;

        /// <summary>Сорти дегустації за алфавітом.</summary>
        public List<Tea> GetByTasting(int idTasting) =>
            SqlExec.Query(_cs,
                "SELECT t.id, t.name, t.id_type, tt.name, t.origin_country, t.price, t.stock " +
                "FROM dbo.Tasting_Tea AS x " +
                "JOIN dbo.Tea AS t ON t.id = x.id_tea " +
                "JOIN dbo.TeaType AS tt ON tt.id = t.id_type " +
                "WHERE x.id_tasting = @d ORDER BY t.name",
                r => new Tea
                {
                    Id = r.GetInt32(0), Name = r.GetString(1), IdType = r.GetInt32(2), TypeName = r.GetString(3),
                    OriginCountry = r.IsDBNull(4) ? null : r.GetString(4), Price = r.GetDecimal(5), Stock = r.GetInt32(6)
                },
                p => p.AddWithValue("@d", idTasting));
    }
}

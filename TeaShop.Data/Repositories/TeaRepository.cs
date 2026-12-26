using System.Collections.Generic;
using Microsoft.Data.SqlClient;
using TeaShop.Data.Models;

namespace TeaShop.Data.Repositories
{
    /// <summary>CRUD для таблиці Tea (сорти чаю).</summary>
    public class TeaRepository
    {
        private readonly string _cs;
        public TeaRepository(string connectionString) { _cs = connectionString; }

        private const string SelectSql =
            "SELECT t.id, t.name, t.id_type, tt.name, t.origin_country, t.price, t.stock " +
            "FROM dbo.Tea AS t JOIN dbo.TeaType AS tt ON tt.id = t.id_type ";

        private static Tea Map(SqlDataReader r) => new Tea
        {
            Id = r.GetInt32(0),
            Name = r.GetString(1),
            IdType = r.GetInt32(2),
            TypeName = r.GetString(3),
            OriginCountry = r.IsDBNull(4) ? null : r.GetString(4),
            Price = r.GetDecimal(5),
            Stock = r.GetInt32(6)
        };

        /// <summary>Додає сорт чаю, повертає його код.</summary>
        public int Create(string name, int idType, string? originCountry, decimal price, int stock = 0) =>
            (int)SqlExec.Scalar(_cs,
                "INSERT INTO dbo.Tea (name, id_type, origin_country, price, stock) " +
                "OUTPUT INSERTED.id VALUES (@n, @t, @c, @p, @s)",
                p =>
                {
                    p.AddWithValue("@n", name);
                    p.AddWithValue("@t", idType);
                    p.AddWithValue("@c", SqlExec.DbVal(originCountry));
                    p.AddWithValue("@p", price);
                    p.AddWithValue("@s", stock);
                })!;

        public Tea? GetById(int id) =>
            SqlExec.QuerySingle(_cs, SelectSql + "WHERE t.id = @id", Map, p => p.AddWithValue("@id", id));

        public List<Tea> GetAll() =>
            SqlExec.Query(_cs, SelectSql + "ORDER BY t.name", Map);

        public List<Tea> GetByType(int idType) =>
            SqlExec.Query(_cs, SelectSql + "WHERE t.id_type = @t ORDER BY t.name", Map,
                p => p.AddWithValue("@t", idType));

        /// <summary>Змінює ціну та залишок сорту (операція за розділом 8.3.1). Ціна не впливає на вже збережені позиції покупок.</summary>
        public bool UpdatePriceAndStock(int id, decimal price, int stock) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.Tea SET price = @p, stock = @s WHERE id = @id",
                p => { p.AddWithValue("@p", price); p.AddWithValue("@s", stock); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Оновлює опис і ціну сорту. Залишок не змінюється, щоб не затерти паралельні продажі.</summary>
        public bool Update(Tea t) =>
            SqlExec.NonQuery(_cs,
                "UPDATE dbo.Tea SET name=@n, id_type=@t, origin_country=@c, price=@p WHERE id=@id",
                p =>
                {
                    p.AddWithValue("@n", t.Name);
                    p.AddWithValue("@t", t.IdType);
                    p.AddWithValue("@c", SqlExec.DbVal(t.OriginCountry));
                    p.AddWithValue("@p", t.Price);
                    p.AddWithValue("@id", t.Id);
                }) > 0;

        /// <summary>Збільшує залишок сорту (приймання товару комірником).</summary>
        public bool AddStock(int id, int quantity) =>
            SqlExec.NonQuery(_cs, "UPDATE dbo.Tea SET stock = stock + @q WHERE id = @id",
                p => { p.AddWithValue("@q", quantity); p.AddWithValue("@id", id); }) > 0;

        /// <summary>Видаляє сорт. Якщо він є в покупках чи дегустаціях, кидає TeaShopException(ForeignKeyViolation).</summary>
        public bool Delete(int id) =>
            SqlExec.NonQuery(_cs, "DELETE FROM dbo.Tea WHERE id = @id", p => p.AddWithValue("@id", id)) > 0;
    }
}

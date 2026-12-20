using System;
using System.Collections.Generic;
using System.Data;
using Microsoft.Data.SqlClient;

namespace TeaShop.Data
{
    /// <summary>
    /// Внутрішній помічник ADO.NET: відкриває зʼєднання, виконує параметризований запит
    /// і перетворює SqlException на TeaShopException. Усі репозиторії працюють через нього.
    /// </summary>
    internal static class SqlExec
    {
        public static int NonQuery(string cs, string sql, Action<SqlParameterCollection>? prm = null,
                                   CommandType type = CommandType.Text)
        {
            return Run(cs, sql, prm, type, cmd => cmd.ExecuteNonQuery());
        }

        public static object? Scalar(string cs, string sql, Action<SqlParameterCollection>? prm = null,
                                     CommandType type = CommandType.Text)
        {
            return Run(cs, sql, prm, type, cmd => cmd.ExecuteScalar());
        }

        public static List<T> Query<T>(string cs, string sql, Func<SqlDataReader, T> map,
                                       Action<SqlParameterCollection>? prm = null)
        {
            return Run(cs, sql, prm, CommandType.Text, cmd =>
            {
                var list = new List<T>();
                using (var r = cmd.ExecuteReader())
                    while (r.Read()) list.Add(map(r));
                return list;
            });
        }

        public static T? QuerySingle<T>(string cs, string sql, Func<SqlDataReader, T> map,
                                        Action<SqlParameterCollection>? prm = null) where T : class
        {
            var list = Query(cs, sql, map, prm);
            return list.Count == 0 ? null : list[0];
        }

        /// <summary>Виконує команду; зʼєднання створюється на кожен виклик і повертається в пул.</summary>
        public static T Run<T>(string cs, string sql, Action<SqlParameterCollection>? prm,
                               CommandType type, Func<SqlCommand, T> exec)
        {
            try
            {
                using (var con = new SqlConnection(cs))
                using (var cmd = new SqlCommand(sql, con) { CommandType = type })
                {
                    prm?.Invoke(cmd.Parameters);
                    con.Open();
                    return exec(cmd);
                }
            }
            catch (SqlException ex)
            {
                throw TeaShopException.From(ex);
            }
        }

        // ---- читання значень, що можуть бути NULL ----
        public static string? Str(SqlDataReader r, string col) => r.IsDBNull(r.GetOrdinal(col)) ? null : r.GetString(r.GetOrdinal(col));
        public static object DbVal(object? v) => v ?? DBNull.Value;
    }
}

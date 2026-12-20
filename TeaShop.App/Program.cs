using TeaShop.Data;

namespace TeaShop.App;

internal static class Program
{
    [STAThread]
    private static void Main()
    {
        ApplicationConfiguration.Initialize();

        string path = Path.Combine(AppContext.BaseDirectory, "connection.txt");
        string cs = File.Exists(path)
            ? File.ReadAllText(path).Trim()
            : @"Server=.\SQLEXPRESS;Database=TeaShop_Main;Trusted_Connection=True;TrustServerCertificate=True";

        var db = new TeaShopContext(cs);
        bool ok;
        try { ok = db.TestConnection(); }
        catch { ok = false; }

        if (!ok)
        {
            MessageBox.Show(
                "Не вдалося підключитися до БД TeaShop_Main.\n" +
                "Перевірте рядок підключення у файлі connection.txt поруч із програмою.\n\n" + cs,
                "Помилка підключення", MessageBoxButtons.OK, MessageBoxIcon.Error);
            return;
        }

        Application.Run(new MainForm(db));
    }
}

using System.Globalization;
using TeaShop.Data;

namespace TeaShop.App;

/// <summary>Вкладка, яку можна оновити даними з БД.</summary>
internal interface IRefreshable
{
    void RefreshData();
}

/// <summary>Спільні допоміжні методи інтерфейсу.</summary>
internal static class Ui
{
    /// <summary>Виконує дію; помилки бібліотеки показує користувачеві українською.</summary>
    public static void Run(Action action)
    {
        try { action(); }
        catch (TeaShopException ex)
        {
            MessageBox.Show(ex.Message, "Операцію не виконано", MessageBoxButtons.OK, MessageBoxIcon.Warning);
        }
        catch (Exception ex)
        {
            MessageBox.Show(ex.Message, "Помилка", MessageBoxButtons.OK, MessageBoxIcon.Error);
        }
    }

    public static bool Confirm(string text) =>
        MessageBox.Show(text, "Підтвердження", MessageBoxButtons.YesNo, MessageBoxIcon.Question) == DialogResult.Yes;

    public static void Info(string text) =>
        MessageBox.Show(text, "Повідомлення", MessageBoxButtons.OK, MessageBoxIcon.Information);

    public static DataGridView Grid() => new DataGridView
    {
        Dock = DockStyle.Fill,
        ReadOnly = true,
        AllowUserToAddRows = false,
        AllowUserToDeleteRows = false,
        AllowUserToResizeRows = false,
        SelectionMode = DataGridViewSelectionMode.FullRowSelect,
        MultiSelect = false,
        AutoSizeColumnsMode = DataGridViewAutoSizeColumnsMode.Fill,
        RowHeadersVisible = false,
        BackgroundColor = SystemColors.Window
    };

    public static bool TryDecimal(string s, out decimal value) =>
        decimal.TryParse(s.Trim().Replace(',', '.'), NumberStyles.Number, CultureInfo.InvariantCulture, out value);

    public static bool TryInt(string s, out int value) => int.TryParse(s.Trim(), out value);

    public static string? NullIfEmpty(string s)
    {
        s = s.Trim();
        return s.Length == 0 ? null : s;
    }

    /// <summary>Перевіряє, що обов'язкові поля непорожні; інакше показує повідомлення.</summary>
    public static bool Filled(params string[] values)
    {
        if (values.Any(v => v.Trim().Length == 0))
        {
            Info("Заповніть усі обов'язкові поля.");
            return false;
        }
        return true;
    }
}

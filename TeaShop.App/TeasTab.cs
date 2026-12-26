using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

internal sealed class TeasTab : UserControl, IRefreshable
{
    private readonly TeaShopContext _db;
    private readonly CrudPanel<Tea> _panel;

    public TeasTab(TeaShopContext db)
    {
        _db = db;
        _panel = new CrudPanel<Tea>(() => db.Teas.GetAll(),
            new Col("Id", "Код"),
            new Col("Name", "Назва"),
            new Col("TypeName", "Вид чаю"),
            new Col("OriginCountry", "Країна"),
            new Col("Price", "Ціна, грн", "N2"),
            new Col("Stock", "Залишок"));

        _panel.Add("Додати сорт", _ => AddTea());
        _panel.Add("Змінити", t => EditTea(t!), true);
        _panel.Add("Прийняти товар", t => AddStock(t!), true);
        _panel.Add("Видалити", t => DeleteTea(t!), true);
        _panel.Add("Оновити", _ => { });
        Controls.Add(_panel);
    }

    public void RefreshData() => _panel.Reload();

    private Tea? AskTea(string title, Tea? src)
    {
        var types = _db.TeaTypes.GetAll();
        var name = new Field("Назва") { Text = src?.Name ?? "" };
        var type = new Field("Вид чаю", FieldKind.Combo)
        {
            Items = types,
            SelectWhen = o => src != null && ((TeaType)o).Id == src.IdType
        };
        var country = new Field("Країна походження") { Text = src?.OriginCountry ?? "" };
        var price = new Field("Ціна, грн") { Text = src == null ? "" : src.Price.ToString("0.00") };
        var stock = new Field("Залишок") { Text = "0" };

        // Залишок вводиться лише для нового сорту; далі він змінюється продажами та прийманням товару
        var fields = new List<Field> { name, type, country, price };
        if (src == null) fields.Add(stock);
        if (!FieldDialog.Ask(title, fields.ToArray())) return null;
        if (name.Text.Length == 0 || type.Selected is not TeaType tt)
        {
            Ui.Info("Вкажіть назву й вид чаю.");
            return null;
        }
        if (!Ui.TryDecimal(price.Text, out decimal p) || !Ui.TryInt(stock.Text, out int s))
        {
            Ui.Info("Ціна й залишок мають бути числами.");
            return null;
        }
        return new Tea
        {
            Id = src?.Id ?? 0,
            Name = name.Text,
            IdType = tt.Id,
            OriginCountry = Ui.NullIfEmpty(country.Text),
            Price = p,
            Stock = s
        };
    }

    private void AddTea()
    {
        var t = AskTea("Новий сорт чаю", null);
        if (t != null) _db.Teas.Create(t.Name, t.IdType, t.OriginCountry, t.Price, t.Stock);
    }

    private void EditTea(Tea src)
    {
        var t = AskTea("Сорт №" + src.Id, src);
        if (t != null) _db.Teas.Update(t);
    }

    private void AddStock(Tea t)
    {
        var qty = new Field("Скільки одиниць прийнято") { Text = "10" };
        if (!FieldDialog.Ask("Приймання товару: " + t.Name, qty)) return;
        if (!Ui.TryInt(qty.Text, out int q) || q <= 0)
        {
            Ui.Info("Кількість має бути цілим числом більше нуля.");
            return;
        }
        _db.Teas.AddStock(t.Id, q);
    }

    private void DeleteTea(Tea t)
    {
        if (!Ui.Confirm("Видалити сорт «" + t.Name + "»?")) return;
        _db.Teas.Delete(t.Id);
    }
}

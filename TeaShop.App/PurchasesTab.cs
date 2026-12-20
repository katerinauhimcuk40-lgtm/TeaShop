using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

internal sealed class PurchasesTab : UserControl, IRefreshable
{
    private readonly TeaShopContext _db;
    private readonly CrudPanel<Purchase> _top;
    private readonly CrudPanel<PurchaseItem> _items;
    private readonly Label _total = new()
    {
        Dock = DockStyle.Bottom,
        Height = 28,
        TextAlign = ContentAlignment.MiddleLeft
    };

    public PurchasesTab(TeaShopContext db)
    {
        _db = db;

        _top = new CrudPanel<Purchase>(() => db.Purchases.GetAll(),
            new Col("Id", "№"),
            new Col("ClientName", "Клієнт"),
            new Col("EmployeeName", "Працівник"),
            new Col("PurchaseDate", "Дата й час", "dd.MM.yyyy HH:mm"));
        _items = new CrudPanel<PurchaseItem>(LoadItems,
            new Col("TeaName", "Сорт"),
            new Col("Quantity", "Кількість"),
            new Col("UnitPrice", "Ціна, грн", "N2"),
            new Col("Total", "Сума, грн", "N2"));

        _top.Add("Нова покупка", _ => NewPurchase());
        _top.Add("Змінити заголовок", p => EditHeader(p!), true);
        _top.Add("Видалити покупку", p => DeletePurchase(p!), true);
        _top.Add("Оновити", _ => { });

        _items.Add("Додати позицію", _ => AddItem());
        _items.Add("Змінити кількість", i => EditItem(i!), true);
        _items.Add("Видалити позицію", i => DeleteItem(i!), true);

        _top.SelectedChanged += (_, _) => _items.Reload();

        var topBox = new GroupBox { Text = "Покупки", Dock = DockStyle.Fill };
        topBox.Controls.Add(_top);
        var itemsBox = new GroupBox { Text = "Позиції вибраної покупки", Dock = DockStyle.Fill };
        itemsBox.Controls.Add(_items);
        itemsBox.Controls.Add(_total);

        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 2 };
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
        layout.Controls.Add(topBox, 0, 0);
        layout.Controls.Add(itemsBox, 0, 1);
        Controls.Add(layout);
    }

    public void RefreshData()
    {
        _top.Reload();
        _items.Reload();
    }

    private List<PurchaseItem> LoadItems()
    {
        var p = _top.Selected;
        var list = p == null ? new List<PurchaseItem>() : _db.PurchaseItems.GetByPurchase(p.Id);
        _total.Text = "  Сума без знижки: " + list.Sum(i => i.Total).ToString("N2") + " грн";
        return list;
    }

    private void NewPurchase()
    {
        using var f = new NewPurchaseForm(_db);
        if (f.ShowDialog(this) == DialogResult.OK)
            Ui.Info("Покупку оформлено, №" + f.CreatedId + ". Залишки на складі зменшено.");
    }

    private void EditHeader(Purchase p)
    {
        var client = new Field("Клієнт", FieldKind.Combo)
        {
            Items = _db.Clients.GetAll(),
            SelectWhen = o => ((Client)o).Id == p.IdClient
        };
        var emp = new Field("Працівник", FieldKind.Combo)
        {
            Items = _db.Employees.GetAll(),
            SelectWhen = o => ((Employee)o).Id == p.IdEmployee
        };
        var date = new Field("Дата й час", FieldKind.Date) { Date = p.PurchaseDate };

        if (!FieldDialog.Ask("Заголовок покупки №" + p.Id, client, emp, date)) return;
        if (client.Selected is not Client c || emp.Selected is not Employee e) return;
        _db.Purchases.Update(p.Id, c.Id, e.Id, date.Date);
    }

    private void DeletePurchase(Purchase p)
    {
        if (!Ui.Confirm("Видалити покупку №" + p.Id + "? Товар повернеться на склад.")) return;
        _db.Purchases.Delete(p.Id);
    }

    private void AddItem()
    {
        var p = _top.Selected;
        if (p == null)
        {
            Ui.Info("Спочатку виберіть покупку.");
            return;
        }
        var tea = new Field("Сорт", FieldKind.Combo) { Items = _db.Teas.GetAll() };
        var qty = new Field("Кількість") { Text = "1" };
        if (!FieldDialog.Ask("Нова позиція в покупці №" + p.Id, tea, qty)) return;
        if (tea.Selected is not Tea t || !Ui.TryInt(qty.Text, out int q))
        {
            Ui.Info("Вкажіть сорт і кількість (ціле число).");
            return;
        }
        _db.PurchaseItems.Add(p.Id, t.Id, q);
    }

    private void EditItem(PurchaseItem item)
    {
        var qty = new Field("Нова кількість") { Text = item.Quantity.ToString() };
        if (!FieldDialog.Ask("Кількість: " + item.TeaName, qty)) return;
        if (!Ui.TryInt(qty.Text, out int q))
        {
            Ui.Info("Кількість має бути цілим числом.");
            return;
        }
        _db.PurchaseItems.UpdateQuantity(item.IdPurchase, item.IdTea, q);
    }

    private void DeleteItem(PurchaseItem item)
    {
        if (!Ui.Confirm("Видалити позицію «" + item.TeaName + "»? Товар повернеться на склад.")) return;
        _db.PurchaseItems.Delete(item.IdPurchase, item.IdTea);
    }
}

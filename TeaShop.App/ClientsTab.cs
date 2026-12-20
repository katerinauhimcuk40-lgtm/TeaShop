using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

internal sealed class ClientsTab : UserControl, IRefreshable
{
    private readonly TeaShopContext _db;
    private readonly CrudPanel<Client> _panel;

    public ClientsTab(TeaShopContext db)
    {
        _db = db;
        _panel = new CrudPanel<Client>(() => db.Clients.GetAll(),
            new Col("Id", "Код"),
            new Col("FullName", "ПІБ"),
            new Col("Phone", "Телефон"),
            new Col("Email", "Email"),
            new Col("RegisteredAt", "Зареєстрований", "dd.MM.yyyy"),
            new Col("DiscountPercent", "Знижка, %"));

        _panel.Add("Додати клієнта", _ => AddClient());
        _panel.Add("Змінити", c => EditClient(c!), true);
        _panel.Add("Картка лояльності", c => EditCard(c!), true);
        _panel.Add("Видалити", c => DeleteClient(c!), true);
        _panel.Add("Оновити", _ => { });
        Controls.Add(_panel);
    }

    public void RefreshData() => _panel.Reload();

    private void AddClient()
    {
        var name = new Field("ПІБ");
        var phone = new Field("Телефон") { Text = "+380" };
        var email = new Field("Email (необов'язково)");
        var disc = new Field("Знижка, % (порожньо: без картки)");
        if (!FieldDialog.Ask("Новий клієнт", name, phone, email, disc)) return;
        if (!Ui.Filled(name.Text, phone.Text)) return;

        byte? d = null;
        if (disc.Text.Length > 0)
        {
            if (!byte.TryParse(disc.Text, out byte v) || v > 100)
            {
                Ui.Info("Знижка має бути числом від 0 до 100.");
                return;
            }
            d = v;
        }
        int id = _db.Clients.Create(name.Text, phone.Text, Ui.NullIfEmpty(email.Text), d);
        Ui.Info("Клієнта додано, код " + id + ".");
    }

    private void EditClient(Client c)
    {
        var name = new Field("ПІБ") { Text = c.FullName };
        var phone = new Field("Телефон") { Text = c.Phone };
        var email = new Field("Email (необов'язково)") { Text = c.Email ?? "" };
        if (!FieldDialog.Ask("Клієнт №" + c.Id, name, phone, email)) return;
        if (!Ui.Filled(name.Text, phone.Text)) return;
        _db.Clients.Update(c.Id, name.Text, phone.Text, Ui.NullIfEmpty(email.Text));
    }

    private void EditCard(Client c)
    {
        var card = _db.LoyaltyCards.GetByClient(c.Id);
        var disc = new Field("Знижка, % (порожньо: анулювати картку)")
        {
            Text = card == null ? "" : card.DiscountPercent.ToString()
        };
        if (!FieldDialog.Ask("Картка лояльності: " + c.FullName, disc)) return;

        if (disc.Text.Length == 0)
        {
            if (card != null) _db.LoyaltyCards.Delete(card.Id);
            return;
        }
        if (!byte.TryParse(disc.Text, out byte v) || v > 100)
        {
            Ui.Info("Знижка має бути числом від 0 до 100.");
            return;
        }
        if (card == null) _db.LoyaltyCards.Create(c.Id, v);
        else _db.LoyaltyCards.UpdateDiscount(card.Id, v);
    }

    private void DeleteClient(Client c)
    {
        if (!Ui.Confirm("Видалити клієнта «" + c.FullName + "»?")) return;
        _db.Clients.Delete(c.Id);
    }
}

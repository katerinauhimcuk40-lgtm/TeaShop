using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

internal sealed class TastingsTab : UserControl, IRefreshable
{
    private readonly TeaShopContext _db;
    private readonly CrudPanel<Tasting> _top;
    private readonly CrudPanel<Tea> _teas;
    private readonly CrudPanel<Client> _people;

    public TastingsTab(TeaShopContext db)
    {
        _db = db;

        _top = new CrudPanel<Tasting>(() => db.Tastings.GetAll(),
            new Col("Id", "№"),
            new Col("Title", "Назва"),
            new Col("TastingDate", "Дата й час", "dd.MM.yyyy HH:mm"),
            new Col("EmployeeName", "Відповідальний"));
        _teas = new CrudPanel<Tea>(LoadTeas,
            new Col("Name", "Сорт"), new Col("TypeName", "Вид"), new Col("OriginCountry", "Країна"));
        _people = new CrudPanel<Client>(LoadPeople,
            new Col("FullName", "Учасник"), new Col("Phone", "Телефон"), new Col("Email", "Email"));

        _top.Add("Додати дегустацію", _ => AddTasting());
        _top.Add("Змінити", t => EditTasting(t!), true);
        _top.Add("Видалити", t => DeleteTasting(t!), true);
        _top.Add("Оновити", _ => { });

        _teas.Add("Додати сорт", _ => AddTea());
        _teas.Add("Прибрати сорт", t => RemoveTea(t!), true);

        _people.Add("Записати клієнта", _ => SignUp());
        _people.Add("Скасувати запис", c => CancelSignUp(c!), true);

        _top.SelectedChanged += (_, _) =>
        {
            _teas.Reload();
            _people.Reload();
        };

        var topBox = new GroupBox { Text = "Дегустації", Dock = DockStyle.Fill };
        topBox.Controls.Add(_top);
        var teasBox = new GroupBox { Text = "Сорти на дегустації", Dock = DockStyle.Fill };
        teasBox.Controls.Add(_teas);
        var peopleBox = new GroupBox { Text = "Записані клієнти", Dock = DockStyle.Fill };
        peopleBox.Controls.Add(_people);

        var bottom = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1 };
        bottom.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        bottom.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 50));
        bottom.Controls.Add(teasBox, 0, 0);
        bottom.Controls.Add(peopleBox, 1, 0);

        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 1, RowCount = 2 };
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
        layout.RowStyles.Add(new RowStyle(SizeType.Percent, 50));
        layout.Controls.Add(topBox, 0, 0);
        layout.Controls.Add(bottom, 0, 1);
        Controls.Add(layout);
    }

    public void RefreshData()
    {
        _top.Reload();
        _teas.Reload();
        _people.Reload();
    }

    private List<Tea> LoadTeas()
    {
        var t = _top.Selected;
        return t == null ? new List<Tea>() : _db.TastingTeas.GetByTasting(t.Id);
    }

    private List<Client> LoadPeople()
    {
        var t = _top.Selected;
        return t == null ? new List<Client>() : _db.ClientTastings.GetParticipants(t.Id);
    }

    private void AddTasting()
    {
        var title = new Field("Назва");
        var date = new Field("Дата й час", FieldKind.Date) { Date = DateTime.Today.AddDays(7).AddHours(18) };
        var emp = new Field("Відповідальний", FieldKind.Combo) { Items = _db.Employees.GetAll() };
        if (!FieldDialog.Ask("Нова дегустація", title, date, emp)) return;
        if (!Ui.Filled(title.Text) || emp.Selected is not Employee e) return;
        _db.Tastings.Create(title.Text, date.Date, e.Id);
    }

    private void EditTasting(Tasting t)
    {
        var title = new Field("Назва") { Text = t.Title };
        var date = new Field("Дата й час", FieldKind.Date) { Date = t.TastingDate };
        var emp = new Field("Відповідальний", FieldKind.Combo)
        {
            Items = _db.Employees.GetAll(),
            SelectWhen = o => ((Employee)o).Id == t.IdEmployee
        };
        if (!FieldDialog.Ask("Дегустація №" + t.Id, title, date, emp)) return;
        if (!Ui.Filled(title.Text) || emp.Selected is not Employee e) return;
        t.Title = title.Text;
        t.TastingDate = date.Date;
        t.IdEmployee = e.Id;
        _db.Tastings.Update(t);
    }

    private void DeleteTasting(Tasting t)
    {
        if (!Ui.Confirm("Видалити дегустацію «" + t.Title + "» разом зі списками сортів і записів?")) return;
        _db.Tastings.Delete(t.Id);
    }

    private void AddTea()
    {
        var t = _top.Selected;
        if (t == null) { Ui.Info("Спочатку виберіть дегустацію."); return; }
        var tea = new Field("Сорт", FieldKind.Combo) { Items = _db.Teas.GetAll() };
        if (!FieldDialog.Ask("Додати сорт до дегустації", tea)) return;
        if (tea.Selected is Tea selected) _db.TastingTeas.Add(t.Id, selected.Id);
    }

    private void RemoveTea(Tea tea)
    {
        var t = _top.Selected;
        if (t == null) return;
        _db.TastingTeas.Remove(t.Id, tea.Id);
    }

    private void SignUp()
    {
        var t = _top.Selected;
        if (t == null) { Ui.Info("Спочатку виберіть дегустацію."); return; }
        var client = new Field("Клієнт", FieldKind.Combo) { Items = _db.Clients.GetAll() };
        if (!FieldDialog.Ask("Записати на «" + t.Title + "»", client)) return;
        if (client.Selected is Client c) _db.ClientTastings.SignUp(c.Id, t.Id);
    }

    private void CancelSignUp(Client c)
    {
        var t = _top.Selected;
        if (t == null) return;
        if (!Ui.Confirm("Скасувати запис «" + c.FullName + "» на дегустацію?")) return;
        _db.ClientTastings.Cancel(c.Id, t.Id);
    }
}

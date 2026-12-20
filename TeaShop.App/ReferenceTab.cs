using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

/// <summary>Довідники: види чаю та працівники.</summary>
internal sealed class ReferenceTab : UserControl, IRefreshable
{
    private readonly TeaShopContext _db;
    private readonly CrudPanel<TeaType> _types;
    private readonly CrudPanel<Employee> _employees;

    public ReferenceTab(TeaShopContext db)
    {
        _db = db;

        _types = new CrudPanel<TeaType>(() => db.TeaTypes.GetAll(),
            new Col("Id", "Код"), new Col("Name", "Вид чаю"));
        _types.Add("Додати", _ => AddType());
        _types.Add("Змінити", t => EditType(t!), true);
        _types.Add("Видалити", t => DeleteType(t!), true);

        _employees = new CrudPanel<Employee>(() => db.Employees.GetAll(),
            new Col("Id", "Код"), new Col("FullName", "ПІБ"), new Col("Position", "Посада"));
        _employees.Add("Додати", _ => AddEmployee());
        _employees.Add("Змінити", e => EditEmployee(e!), true);
        _employees.Add("Видалити", e => DeleteEmployee(e!), true);

        var left = new GroupBox { Text = "Види чаю", Dock = DockStyle.Fill };
        left.Controls.Add(_types);
        var right = new GroupBox { Text = "Працівники", Dock = DockStyle.Fill };
        right.Controls.Add(_employees);

        var layout = new TableLayoutPanel { Dock = DockStyle.Fill, ColumnCount = 2, RowCount = 1 };
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 40));
        layout.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 60));
        layout.Controls.Add(left, 0, 0);
        layout.Controls.Add(right, 1, 0);
        Controls.Add(layout);
    }

    public void RefreshData()
    {
        _types.Reload();
        _employees.Reload();
    }

    private void AddType()
    {
        var name = new Field("Назва виду чаю");
        if (!FieldDialog.Ask("Новий вид чаю", name) || !Ui.Filled(name.Text)) return;
        _db.TeaTypes.Create(name.Text);
    }

    private void EditType(TeaType t)
    {
        var name = new Field("Назва виду чаю") { Text = t.Name };
        if (!FieldDialog.Ask("Вид чаю №" + t.Id, name) || !Ui.Filled(name.Text)) return;
        _db.TeaTypes.Update(t.Id, name.Text);
    }

    private void DeleteType(TeaType t)
    {
        if (!Ui.Confirm("Видалити вид чаю «" + t.Name + "»?")) return;
        _db.TeaTypes.Delete(t.Id);
    }

    private void AddEmployee()
    {
        var name = new Field("ПІБ");
        var pos = new Field("Посада");
        if (!FieldDialog.Ask("Новий працівник", name, pos) || !Ui.Filled(name.Text, pos.Text)) return;
        _db.Employees.Create(name.Text, pos.Text);
    }

    private void EditEmployee(Employee e)
    {
        var name = new Field("ПІБ") { Text = e.FullName };
        var pos = new Field("Посада") { Text = e.Position };
        if (!FieldDialog.Ask("Працівник №" + e.Id, name, pos) || !Ui.Filled(name.Text, pos.Text)) return;
        _db.Employees.Update(e.Id, name.Text, pos.Text);
    }

    private void DeleteEmployee(Employee e)
    {
        if (!Ui.Confirm("Видалити працівника «" + e.FullName + "»?")) return;
        _db.Employees.Delete(e.Id);
    }
}

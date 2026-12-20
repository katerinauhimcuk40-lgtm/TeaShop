using System.ComponentModel;
using TeaShop.Data;
using TeaShop.Data.Models;

namespace TeaShop.App;

/// <summary>Рядок кошика у вікні нової покупки.</summary>
internal sealed class CartLine
{
    public int IdTea { get; set; }
    public string TeaName { get; set; } = "";
    public int Quantity { get; set; }
    public decimal Price { get; set; }
    public decimal Sum => Quantity * Price;
}

/// <summary>Оформлення покупки: клієнт, працівник і кошик; зберігається через usp_AddPurchase.</summary>
internal sealed class NewPurchaseForm : Form
{
    private readonly TeaShopContext _db;
    private readonly ComboBox _client = new() { DropDownStyle = ComboBoxStyle.DropDownList, Dock = DockStyle.Fill };
    private readonly ComboBox _employee = new() { DropDownStyle = ComboBoxStyle.DropDownList, Dock = DockStyle.Fill };
    private readonly BindingList<CartLine> _lines = new();
    private readonly DataGridView _grid = Ui.Grid();
    private readonly Label _total = new() { Dock = DockStyle.Fill, TextAlign = ContentAlignment.MiddleLeft };
    private List<Tea> _teas = new();

    public int? CreatedId { get; private set; }

    public NewPurchaseForm(TeaShopContext db)
    {
        _db = db;
        Text = "Нова покупка";
        Width = 760;
        Height = 540;
        MinimumSize = new Size(620, 420);
        StartPosition = FormStartPosition.CenterParent;

        List<Client> clients = new();
        List<Employee> employees = new();
        Ui.Run(() =>
        {
            clients = db.Clients.GetAll();
            employees = db.Employees.GetAll();
            _teas = db.Teas.GetAll();
        });
        _client.DataSource = clients;
        _employee.DataSource = employees;
        _client.SelectedIndexChanged += (_, _) => UpdateTotal();

        _grid.AutoGenerateColumns = false;
        _grid.Columns.Add(new DataGridViewTextBoxColumn { DataPropertyName = "TeaName", HeaderText = "Сорт" });
        _grid.Columns.Add(new DataGridViewTextBoxColumn { DataPropertyName = "Quantity", HeaderText = "Кількість" });
        _grid.Columns.Add(new DataGridViewTextBoxColumn
        {
            DataPropertyName = "Price",
            HeaderText = "Ціна, грн",
            DefaultCellStyle = { Format = "N2" }
        });
        _grid.Columns.Add(new DataGridViewTextBoxColumn
        {
            DataPropertyName = "Sum",
            HeaderText = "Сума, грн",
            DefaultCellStyle = { Format = "N2" }
        });
        _grid.DataSource = _lines;

        var header = new TableLayoutPanel
        {
            Dock = DockStyle.Top,
            AutoSize = true,
            ColumnCount = 2,
            Padding = new Padding(8)
        };
        header.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        header.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        header.Controls.Add(new Label { Text = "Клієнт", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 0);
        header.Controls.Add(_client, 1, 0);
        header.Controls.Add(new Label { Text = "Працівник", AutoSize = true, Anchor = AnchorStyles.Left }, 0, 1);
        header.Controls.Add(_employee, 1, 1);

        var addBtn = new Button { Text = "Додати рядок", AutoSize = true };
        addBtn.Click += (_, _) => AddLine();
        var delBtn = new Button { Text = "Видалити рядок", AutoSize = true };
        delBtn.Click += (_, _) => RemoveLine();
        var linesBar = new FlowLayoutPanel { Dock = DockStyle.Top, AutoSize = true, Padding = new Padding(4) };
        linesBar.Controls.Add(addBtn);
        linesBar.Controls.Add(delBtn);

        var okBtn = new Button { Text = "Оформити покупку", AutoSize = true };
        okBtn.Click += (_, _) => Submit();
        var cancelBtn = new Button { Text = "Скасувати", AutoSize = true, DialogResult = DialogResult.Cancel };
        var buttons = new FlowLayoutPanel
        {
            AutoSize = true,
            AutoSizeMode = AutoSizeMode.GrowAndShrink,
            WrapContents = false,
            FlowDirection = FlowDirection.RightToLeft,
            Anchor = AnchorStyles.Right
        };
        buttons.Controls.Add(cancelBtn);
        buttons.Controls.Add(okBtn);

        var bottom = new TableLayoutPanel
        {
            Dock = DockStyle.Bottom,
            Height = 56,
            ColumnCount = 2,
            RowCount = 1,
            Padding = new Padding(6)
        };
        bottom.ColumnStyles.Add(new ColumnStyle(SizeType.Percent, 100));
        bottom.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        bottom.RowStyles.Add(new RowStyle(SizeType.Percent, 100));
        bottom.Controls.Add(_total, 0, 0);
        bottom.Controls.Add(buttons, 1, 0);

        Controls.Add(_grid);
        Controls.Add(linesBar);
        Controls.Add(header);
        Controls.Add(bottom);
        CancelButton = cancelBtn;

        UpdateTotal();
    }

    private void AddLine()
    {
        var tea = new Field("Сорт", FieldKind.Combo) { Items = _teas };
        var qty = new Field("Кількість") { Text = "1" };
        if (!FieldDialog.Ask("Додати до покупки", tea, qty)) return;
        if (tea.Selected is not Tea t || !Ui.TryInt(qty.Text, out int q) || q <= 0)
        {
            Ui.Info("Вкажіть сорт і кількість більше нуля.");
            return;
        }

        var existing = _lines.FirstOrDefault(l => l.IdTea == t.Id);
        if (existing != null)
        {
            existing.Quantity += q;
            _lines.ResetBindings();
        }
        else
        {
            _lines.Add(new CartLine { IdTea = t.Id, TeaName = t.Name, Quantity = q, Price = t.Price });
        }
        UpdateTotal();
    }

    private void RemoveLine()
    {
        if (_grid.CurrentRow?.DataBoundItem is CartLine line)
        {
            _lines.Remove(line);
            UpdateTotal();
        }
    }

    private void UpdateTotal()
    {
        decimal sum = _lines.Sum(l => l.Sum);
        var client = _client.SelectedItem as Client;
        int discount = client?.DiscountPercent ?? 0;
        string text = "Сума: " + sum.ToString("N2") + " грн";
        if (discount > 0)
            text += "   |   знижка " + discount + "%: до сплати " + (sum * (100 - discount) / 100).ToString("N2") + " грн";
        _total.Text = text;
    }

    private void Submit()
    {
        if (_client.SelectedItem is not Client c || _employee.SelectedItem is not Employee e)
        {
            Ui.Info("Виберіть клієнта й працівника.");
            return;
        }
        if (_lines.Count == 0)
        {
            Ui.Info("Додайте хоча б одну позицію.");
            return;
        }
        Ui.Run(() =>
        {
            CreatedId = _db.Purchases.Create(c.Id, e.Id,
                _lines.Select(l => new PurchaseLine(l.IdTea, l.Quantity)).ToList());
            DialogResult = DialogResult.OK;
        });
    }
}

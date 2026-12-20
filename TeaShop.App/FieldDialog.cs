namespace TeaShop.App;

internal enum FieldKind { Text, Combo, Date }

/// <summary>Одне поле універсального діалогу введення.</summary>
internal sealed class Field
{
    public string Label { get; }
    public FieldKind Kind { get; }
    public string Text { get; set; } = "";
    public object? Selected { get; set; }
    public IEnumerable<object>? Items { get; set; }
    /// <summary>Яким елементом списку заповнити поле на початку (для редагування).</summary>
    public Func<object, bool>? SelectWhen { get; set; }
    public DateTime Date { get; set; } = DateTime.Now;

    public Field(string label, FieldKind kind = FieldKind.Text)
    {
        Label = label;
        Kind = kind;
    }
}

/// <summary>Універсальний діалог: рядок тексту, випадаючий список або дата й час.</summary>
internal sealed class FieldDialog : Form
{
    private readonly List<(Field Field, Control Control)> _rows = new();

    private FieldDialog(string title, Field[] fields)
    {
        Text = title;
        FormBorderStyle = FormBorderStyle.FixedDialog;
        StartPosition = FormStartPosition.CenterParent;
        MaximizeBox = false;
        MinimizeBox = false;
        ShowInTaskbar = false;
        AutoSize = true;
        AutoSizeMode = AutoSizeMode.GrowAndShrink;
        Padding = new Padding(12);

        var table = new TableLayoutPanel { AutoSize = true, ColumnCount = 2 };
        table.ColumnStyles.Add(new ColumnStyle(SizeType.AutoSize));
        table.ColumnStyles.Add(new ColumnStyle(SizeType.Absolute, 300));

        foreach (var f in fields)
        {
            Control c = f.Kind switch
            {
                FieldKind.Combo => MakeCombo(f),
                FieldKind.Date => new DateTimePicker
                {
                    Format = DateTimePickerFormat.Custom,
                    CustomFormat = "dd.MM.yyyy HH:mm",
                    Value = f.Date
                },
                _ => new TextBox { Text = f.Text }
            };
            c.Dock = DockStyle.Fill;
            var label = new Label
            {
                Text = f.Label,
                AutoSize = true,
                Anchor = AnchorStyles.Left,
                Margin = new Padding(3, 8, 12, 3)
            };
            table.Controls.Add(label);
            table.Controls.Add(c);
            _rows.Add((f, c));
        }

        var ok = new Button { Text = "OK", AutoSize = true };
        var cancel = new Button { Text = "Скасувати", AutoSize = true, DialogResult = DialogResult.Cancel };
        ok.Click += (_, _) =>
        {
            Collect();
            DialogResult = DialogResult.OK;
        };

        var buttons = new FlowLayoutPanel
        {
            AutoSize = true,
            FlowDirection = FlowDirection.RightToLeft,
            Dock = DockStyle.Fill,
            Margin = new Padding(0, 10, 0, 0)
        };
        buttons.Controls.Add(cancel);
        buttons.Controls.Add(ok);
        table.Controls.Add(buttons);
        table.SetColumnSpan(buttons, 2);

        AcceptButton = ok;
        CancelButton = cancel;
        Controls.Add(table);
    }

    private static ComboBox MakeCombo(Field f)
    {
        var cb = new ComboBox { DropDownStyle = ComboBoxStyle.DropDownList };
        if (f.Items != null)
        {
            foreach (var item in f.Items) cb.Items.Add(item);
        }
        if (f.SelectWhen != null)
        {
            foreach (var item in cb.Items)
            {
                if (f.SelectWhen(item)) { cb.SelectedItem = item; break; }
            }
        }
        if (cb.SelectedIndex < 0 && cb.Items.Count > 0) cb.SelectedIndex = 0;
        return cb;
    }

    private void Collect()
    {
        foreach (var (f, c) in _rows)
        {
            switch (f.Kind)
            {
                case FieldKind.Combo: f.Selected = ((ComboBox)c).SelectedItem; break;
                case FieldKind.Date: f.Date = ((DateTimePicker)c).Value; break;
                default: f.Text = c.Text.Trim(); break;
            }
        }
    }

    /// <summary>Показує діалог; true, якщо натиснуто OK (значення лежать у полях).</summary>
    public static bool Ask(string title, params Field[] fields)
    {
        using var dlg = new FieldDialog(title, fields);
        return dlg.ShowDialog() == DialogResult.OK;
    }
}

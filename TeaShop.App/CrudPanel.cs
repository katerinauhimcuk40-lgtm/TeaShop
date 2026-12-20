namespace TeaShop.App;

/// <summary>Опис стовпця таблиці: властивість моделі, заголовок, формат.</summary>
internal sealed record Col(string Name, string Header, string? Format = null);

/// <summary>Таблиця з панеллю кнопок: показує список записів і виконує дії над вибраним рядком.</summary>
internal sealed class CrudPanel<T> : UserControl where T : class
{
    private readonly Func<List<T>> _load;
    private readonly Col[] _cols;
    private readonly FlowLayoutPanel _bar = new()
    {
        Dock = DockStyle.Top,
        AutoSize = true,
        WrapContents = true,
        Padding = new Padding(2)
    };

    public DataGridView Grid { get; } = Ui.Grid();

    /// <summary>Спрацьовує, коли змінився вибраний рядок.</summary>
    public event EventHandler? SelectedChanged;

    public CrudPanel(Func<List<T>> load, params Col[] cols)
    {
        _load = load;
        _cols = cols;
        Dock = DockStyle.Fill;
        Controls.Add(Grid);
        Controls.Add(_bar);
        Grid.SelectionChanged += (_, _) => SelectedChanged?.Invoke(this, EventArgs.Empty);
    }

    public T? Selected => Grid.CurrentRow?.DataBoundItem as T;

    /// <summary>Додає кнопку. Після дії таблиця оновлюється (якщо reload = true).</summary>
    public Button Add(string text, Action<T?> action, bool needsSelection = false, bool reload = true)
    {
        var b = new Button { Text = text, AutoSize = true, Padding = new Padding(6, 2, 6, 2) };
        b.Click += (_, _) =>
        {
            var sel = Selected;
            if (needsSelection && sel == null)
            {
                Ui.Info("Спочатку виберіть рядок у таблиці.");
                return;
            }
            Ui.Run(() => action(sel));
            if (reload) Reload();
        };
        _bar.Controls.Add(b);
        return b;
    }

    public void Reload()
    {
        int idx = Grid.CurrentRow?.Index ?? -1;
        List<T> data = new();
        Ui.Run(() => data = _load());
        Grid.DataSource = data;

        foreach (DataGridViewColumn c in Grid.Columns)
        {
            var m = _cols.FirstOrDefault(x => x.Name == c.DataPropertyName);
            if (m == null) { c.Visible = false; continue; }
            c.HeaderText = m.Header;
            if (m.Format != null) c.DefaultCellStyle.Format = m.Format;
        }

        int pos = 0;
        foreach (var m in _cols)
        {
            var col = Grid.Columns.Cast<DataGridViewColumn>().FirstOrDefault(c => c.DataPropertyName == m.Name);
            if (col != null) col.DisplayIndex = pos++;
        }

        if (idx >= 0 && idx < Grid.Rows.Count)
        {
            var first = Grid.Columns.Cast<DataGridViewColumn>().FirstOrDefault(c => c.Visible);
            if (first != null) Grid.CurrentCell = Grid.Rows[idx].Cells[first.Index];
        }
    }
}

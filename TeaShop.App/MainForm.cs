using TeaShop.Data;

namespace TeaShop.App;

internal sealed class MainForm : Form
{
    private readonly TabControl _tabs = new() { Dock = DockStyle.Fill };

    public MainForm(TeaShopContext db)
    {
        Text = "Магазин-виставка чаю: тестовий додаток бібліотеки TeaShop.Data";
        Width = 1150;
        Height = 740;
        StartPosition = FormStartPosition.CenterScreen;

        _tabs.TabPages.Add(Page("Клієнти", new ClientsTab(db)));
        _tabs.TabPages.Add(Page("Покупки", new PurchasesTab(db)));
        _tabs.TabPages.Add(Page("Дегустації", new TastingsTab(db)));
        _tabs.TabPages.Add(Page("Сорти чаю", new TeasTab(db)));
        _tabs.TabPages.Add(Page("Довідники", new ReferenceTab(db)));
        Controls.Add(_tabs);

        _tabs.SelectedIndexChanged += (_, _) => RefreshCurrent();
        Shown += (_, _) => RefreshCurrent();
    }

    private static TabPage Page(string title, Control content)
    {
        var page = new TabPage(title);
        content.Dock = DockStyle.Fill;
        page.Controls.Add(content);
        return page;
    }

    private void RefreshCurrent()
    {
        var page = _tabs.SelectedTab;
        if (page != null && page.Controls.Count > 0 && page.Controls[0] is IRefreshable r)
            r.RefreshData();
    }
}

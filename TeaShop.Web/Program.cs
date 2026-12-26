using System.Globalization;
using TeaShop.Data;
using TeaShop.Web.Components;

var builder = WebApplication.CreateBuilder(args);

var cs = builder.Configuration.GetConnectionString("TeaShop")
    ?? throw new InvalidOperationException("Не задано ConnectionStrings__TeaShop.");

CultureInfo.DefaultThreadCurrentCulture = CultureInfo.DefaultThreadCurrentUICulture = new CultureInfo("uk-UA");

builder.Services.AddSingleton(new TeaShopContext(cs));
builder.Services.AddRazorComponents().AddInteractiveServerComponents();

var app = builder.Build();
app.UseAntiforgery();
app.MapStaticAssets();
app.MapRazorComponents<App>().AddInteractiveServerRenderMode();
app.Run();

using System;
using System.Collections.Generic;

namespace TeaShop.Data.Models
{
    /// <summary>Вид чаю (таблиця TeaType).</summary>
    public class TeaType
    {
        public int Id { get; set; }
        public string Name { get; set; } = "";
        public override string ToString() => Name;
    }

    /// <summary>Сорт чаю (таблиця Tea).</summary>
    public class Tea
    {
        public int Id { get; set; }
        public string Name { get; set; } = "";
        public int IdType { get; set; }
        /// <summary>Назва виду чаю (заповнюється при читанні з JOIN).</summary>
        public string? TypeName { get; set; }
        public string? OriginCountry { get; set; }
        public decimal Price { get; set; }
        public int Stock { get; set; }
        public override string ToString() => Name;
    }

    /// <summary>Клієнт (таблиця Client).</summary>
    public class Client
    {
        public int Id { get; set; }
        public string FullName { get; set; } = "";
        public string Phone { get; set; } = "";
        public string? Email { get; set; }
        public DateTime RegisteredAt { get; set; }
        /// <summary>Знижка з картки лояльності; null, якщо картки немає (заповнюється при читанні).</summary>
        public byte? DiscountPercent { get; set; }
        public override string ToString() => FullName;
    }

    /// <summary>Картка лояльності (таблиця LoyaltyCard).</summary>
    public class LoyaltyCard
    {
        public int Id { get; set; }
        public int IdClient { get; set; }
        public byte DiscountPercent { get; set; }
        public DateTime IssuedAt { get; set; }
    }

    /// <summary>Працівник (таблиця Employee).</summary>
    public class Employee
    {
        public int Id { get; set; }
        public string FullName { get; set; } = "";
        public string Position { get; set; } = "";
        public override string ToString() => FullName;
    }

    /// <summary>Рядок покупки, що передається в метод створення покупки: сорт і кількість.</summary>
    public class PurchaseLine
    {
        public int IdTea { get; set; }
        public int Quantity { get; set; }
        public PurchaseLine() { }
        public PurchaseLine(int idTea, int quantity) { IdTea = idTea; Quantity = quantity; }
    }

    /// <summary>Позиція покупки (таблиця PurchaseItem).</summary>
    public class PurchaseItem
    {
        public int IdPurchase { get; set; }
        public int IdTea { get; set; }
        public string? TeaName { get; set; }
        public int Quantity { get; set; }
        public decimal UnitPrice { get; set; }
        public decimal Total => Quantity * UnitPrice;
    }

    /// <summary>Покупка (таблиця Purchase) разом із позиціями.</summary>
    public class Purchase
    {
        public int Id { get; set; }
        public int IdClient { get; set; }
        public string? ClientName { get; set; }
        public int IdEmployee { get; set; }
        public string? EmployeeName { get; set; }
        public DateTime PurchaseDate { get; set; }
        public List<PurchaseItem> Items { get; set; } = new List<PurchaseItem>();
        /// <summary>Сума покупки без знижки.</summary>
        public decimal Total { get { decimal s = 0; foreach (var i in Items) s += i.Total; return s; } }
    }

    /// <summary>Дегустація (таблиця Tasting).</summary>
    public class Tasting
    {
        public int Id { get; set; }
        public string Title { get; set; } = "";
        public DateTime TastingDate { get; set; }
        public int IdEmployee { get; set; }
        public string? EmployeeName { get; set; }
        public override string ToString() => Title;
    }
}

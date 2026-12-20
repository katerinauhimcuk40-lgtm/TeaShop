using TeaShop.Data.Repositories;

namespace TeaShop.Data
{
    /// <summary>
    /// Точка входу бібліотеки: створюється з рядком підключення до БД TeaShop_Main
    /// і дає доступ до класів CRUD для кожної таблиці.
    /// </summary>
    /// <example>
    /// var db = new TeaShopContext(@"Server=.\SQLEXPRESS;Database=TeaShop_Main;Trusted_Connection=True;TrustServerCertificate=True");
    /// int id = db.Clients.Create("Іваненко Іван", "+380671112233", null, 5);
    /// </example>
    public class TeaShopContext
    {
        public string ConnectionString { get; }

        public TeaTypeRepository TeaTypes { get; }
        public TeaRepository Teas { get; }
        public EmployeeRepository Employees { get; }
        public ClientRepository Clients { get; }
        public LoyaltyCardRepository LoyaltyCards { get; }
        public PurchaseRepository Purchases { get; }
        public PurchaseItemRepository PurchaseItems { get; }
        public TastingRepository Tastings { get; }
        public TastingTeaRepository TastingTeas { get; }
        public ClientTastingRepository ClientTastings { get; }

        public TeaShopContext(string connectionString)
        {
            ConnectionString = connectionString;
            TeaTypes = new TeaTypeRepository(connectionString);
            Teas = new TeaRepository(connectionString);
            Employees = new EmployeeRepository(connectionString);
            Clients = new ClientRepository(connectionString);
            LoyaltyCards = new LoyaltyCardRepository(connectionString);
            Purchases = new PurchaseRepository(connectionString);
            PurchaseItems = new PurchaseItemRepository(connectionString);
            Tastings = new TastingRepository(connectionString);
            TastingTeas = new TastingTeaRepository(connectionString);
            ClientTastings = new ClientTastingRepository(connectionString);
        }

        /// <summary>Перевіряє підключення до БД; false, якщо сервер недоступний.</summary>
        public bool TestConnection()
        {
            try { SqlExec.Scalar(ConnectionString, "SELECT 1"); return true; }
            catch (TeaShopException) { return false; }
        }
    }
}

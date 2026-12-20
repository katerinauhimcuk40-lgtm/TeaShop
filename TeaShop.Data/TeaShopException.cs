using System;
using Microsoft.Data.SqlClient;

namespace TeaShop.Data
{
    /// <summary>Коди помилок бізнес-логіки. Значення 50001-50021 збігаються з кодами THROW у stored procedures.</summary>
    public enum TeaShopError
    {
        Unknown = 0,
        /// <summary>Покупка без жодної позиції (usp_AddPurchase).</summary>
        EmptyPurchase = 50001,
        /// <summary>У списку позицій є неіснуючий сорт чаю (usp_AddPurchase).</summary>
        UnknownTea = 50002,
        /// <summary>Недостатньо товару на складі (usp_AddPurchase).</summary>
        InsufficientStock = 50003,
        /// <summary>Клієнт уже записаний на дегустацію (usp_SignUpForTasting).</summary>
        AlreadySignedUp = 50010,
        /// <summary>У клієнта є покупки або записи на дегустації (usp_DeleteClient).</summary>
        ClientHasRelatedData = 50020,
        /// <summary>Клієнта з таким кодом не знайдено (usp_DeleteClient).</summary>
        ClientNotFound = 50021,
        /// <summary>Порушення унікальності (телефон, email, назва виду чаю, картка клієнта тощо).</summary>
        DuplicateValue = 2627,
        /// <summary>Порушення зовнішнього ключа: запис має залежні дані або посилається на неіснуючий запис.</summary>
        ForeignKeyViolation = 547,
        /// <summary>Порушення CHECK/NOT NULL або іншого обмеження цілісності.</summary>
        ConstraintViolation = 515,
    }

    /// <summary>
    /// Єдиний тип виняткової ситуації бібліотеки. Містить код помилки <see cref="Error"/>,
    /// зрозуміле повідомлення українською та оригінальний <see cref="SqlException"/> у InnerException.
    /// </summary>
    public class TeaShopException : Exception
    {
        public TeaShopError Error { get; }

        /// <summary>Номер помилки SQL Server (для діагностики), 0 якщо помилка не з БД.</summary>
        public int SqlNumber { get; }

        public TeaShopException(TeaShopError error, string message, Exception? inner = null, int sqlNumber = 0)
            : base(message, inner)
        {
            Error = error;
            SqlNumber = sqlNumber;
        }

        private const string ConstraintMessage =
            "Значення не відповідає обмеженням: обов'язкове поле порожнє, значення завелике " +
            "або число поза допустимим діапазоном (ціна й кількість більші за 0, знижка від 0 до 100).";

        /// <summary>Перетворює SqlException на TeaShopException з людським повідомленням.</summary>
        internal static TeaShopException From(SqlException ex)
        {
            switch (ex.Number)
            {
                case 50001:
                case 50002:
                case 50003:
                case 50010:
                case 50020:
                case 50021:
                    // Текст повідомлення вже українською задано в THROW самої процедури
                    return new TeaShopException((TeaShopError)ex.Number, ex.Message, ex, ex.Number);
                case 2601:
                case 2627:
                    return new TeaShopException(TeaShopError.DuplicateValue,
                        "Таке значення вже існує (телефон, email, назва або інше унікальне поле).", ex, ex.Number);
                case 547:
                    // SQL Server повертає 547 і для FOREIGN KEY, і для CHECK. Імена обмежень (у лапках у тексті
                    // помилки) не залежать від мови сервера, тому CHECK-обмеження (CK_...) відрізняємо за іменем.
                    if (ex.Message.Contains("\"CK_"))
                        return new TeaShopException(TeaShopError.ConstraintViolation, ConstraintMessage, ex, ex.Number);
                    return new TeaShopException(TeaShopError.ForeignKeyViolation,
                        "Операція порушує зв'язки між таблицями: запис використовується в інших таблицях " +
                        "або посилається на неіснуючий запис.", ex, ex.Number);
                case 515:
                case 2628:
                case 8152:
                    return new TeaShopException(TeaShopError.ConstraintViolation, ConstraintMessage, ex, ex.Number);
                default:
                    return new TeaShopException(TeaShopError.Unknown,
                        "Помилка бази даних: " + ex.Message, ex, ex.Number);
            }
        }
    }
}


USE TeaShop_Main;
GO

DROP PROCEDURE IF EXISTS dbo.usp_AddClient;
DROP PROCEDURE IF EXISTS dbo.usp_AddPurchase;
DROP PROCEDURE IF EXISTS dbo.usp_SignUpForTasting;
DROP PROCEDURE IF EXISTS dbo.usp_DeleteClient;
DROP TYPE IF EXISTS dbo.PurchaseItemList;
GO

CREATE TYPE dbo.PurchaseItemList AS TABLE (
    id_tea    INT NOT NULL PRIMARY KEY,           
    quantity  INT NOT NULL CHECK (quantity > 0)
);
GO

CREATE PROCEDURE dbo.usp_AddClient
    @full_name         NVARCHAR(150),
    @phone             NVARCHAR(20),
    @email             NVARCHAR(100) = NULL,
    @discount_percent  TINYINT       = NULL,     
    @id_client         INT           OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.Client (full_name, phone, email)
        VALUES (@full_name, @phone, @email);

        SET @id_client = SCOPE_IDENTITY();

        IF @discount_percent IS NOT NULL
            INSERT INTO dbo.LoyaltyCard (id_client, discount_percent)
            VALUES (@id_client, @discount_percent);

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;                                   
    END CATCH
END
GO

CREATE PROCEDURE dbo.usp_AddPurchase
    @id_client    INT,
    @id_employee  INT,
    @items        dbo.PurchaseItemList READONLY,
    @id_purchase  INT OUTPUT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF NOT EXISTS (SELECT 1 FROM @items)
        THROW 50001, N'Покупка має містити хоча б одну позицію.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        IF EXISTS (SELECT 1 FROM @items AS i
                   WHERE NOT EXISTS (SELECT 1 FROM dbo.Tea AS t WHERE t.id = i.id_tea))
            THROW 50002, N'У списку є невідомий сорт чаю.', 1;

        IF EXISTS (SELECT 1
                   FROM @items AS i
                   JOIN dbo.Tea AS t WITH (UPDLOCK, HOLDLOCK) ON t.id = i.id_tea
                   WHERE t.stock < i.quantity)
            THROW 50003, N'Недостатньо товару на складі.', 1;

        INSERT INTO dbo.Purchase (id_client, id_employee)
        VALUES (@id_client, @id_employee);

        SET @id_purchase = SCOPE_IDENTITY();

        INSERT INTO dbo.PurchaseItem (id_purchase, id_tea, quantity, unit_price)
        SELECT @id_purchase, i.id_tea, i.quantity, t.price
        FROM @items AS i
        JOIN dbo.Tea AS t ON t.id = i.id_tea;

        UPDATE t
        SET t.stock = t.stock - i.quantity
        FROM dbo.Tea AS t
        JOIN @items AS i ON i.id_tea = t.id;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

CREATE PROCEDURE dbo.usp_SignUpForTasting
    @id_client   INT,
    @id_tasting  INT
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (SELECT 1 FROM dbo.Client_Tasting
               WHERE id_client = @id_client AND id_tasting = @id_tasting)
        THROW 50010, N'Клієнт уже записаний на цю дегустацію.', 1;

    INSERT INTO dbo.Client_Tasting (id_client, id_tasting)
    VALUES (@id_client, @id_tasting);
END
GO

CREATE PROCEDURE dbo.usp_DeleteClient
    @id_client INT
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;

    IF EXISTS (SELECT 1 FROM dbo.Purchase       WHERE id_client = @id_client)
    OR EXISTS (SELECT 1 FROM dbo.Client_Tasting WHERE id_client = @id_client)
        THROW 50020, N'Не можна видалити клієнта, який має покупки або записи на дегустації.', 1;

    BEGIN TRY
        BEGIN TRANSACTION;

        DELETE FROM dbo.LoyaltyCard WHERE id_client = @id_client;
        DELETE FROM dbo.Client      WHERE id = @id_client;

        IF @@ROWCOUNT = 0
            THROW 50021, N'Клієнта з таким кодом не знайдено.', 1;

        COMMIT TRANSACTION;
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0 ROLLBACK TRANSACTION;
        THROW;
    END CATCH
END
GO

PRINT N'Процедури TeaShop_Main створено: 4.';
GO

BEGIN TRANSACTION;
DECLARE @new_client INT;
EXEC dbo.usp_AddClient
     @full_name = N'Тестова Клієнтка', @phone = N'+380509990009',
     @email = N'test@example.com', @discount_percent = 7,
     @id_client = @new_client OUTPUT;
SELECT c.id, c.full_name, lc.discount_percent
FROM dbo.Client AS c
LEFT JOIN dbo.LoyaltyCard AS lc ON lc.id_client = c.id
WHERE c.id = @new_client;
ROLLBACK TRANSACTION;
GO

BEGIN TRANSACTION;
DECLARE @items dbo.PurchaseItemList, @new_purchase INT;
INSERT INTO @items (id_tea, quantity) VALUES (2, 2), (4, 1);   -- Сенча x2, Да Хун Пао x1
EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1,
     @items = @items, @id_purchase = @new_purchase OUTPUT;
SELECT pi.id_purchase, t.name, pi.quantity, pi.unit_price, t.stock AS [залишок після]
FROM dbo.PurchaseItem AS pi
JOIN dbo.Tea AS t ON t.id = pi.id_tea
WHERE pi.id_purchase = @new_purchase;
ROLLBACK TRANSACTION;
GO

BEGIN TRY
    DECLARE @items2 dbo.PurchaseItemList, @p INT;
    INSERT INTO @items2 (id_tea, quantity) VALUES (1, 1000);
    EXEC dbo.usp_AddPurchase @id_client = 1, @id_employee = 1,
         @items = @items2, @id_purchase = @p OUTPUT;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS [Код], ERROR_MESSAGE() AS [Повідомлення];
END CATCH
GO

BEGIN TRY
    EXEC dbo.usp_DeleteClient @id_client = 1;
END TRY
BEGIN CATCH
    SELECT ERROR_NUMBER() AS [Код], ERROR_MESSAGE() AS [Повідомлення];
END CATCH
GO

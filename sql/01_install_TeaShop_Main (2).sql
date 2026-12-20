/* =====================================================================
   01_install_TeaShop_Main.sql
   БД №1 (TeaShop_Main): повна ERD, 10 таблиць.
   СУБД: Microsoft SQL Server. Скрипт можна запускати повторно:
   існуюча база з такою назвою буде видалена й створена знову.
   Запуск у SSMS: відкрити файл, натиснути Execute (F5).
   ===================================================================== */

USE master;
GO

IF DB_ID(N'TeaShop_Main') IS NOT NULL
BEGIN
    ALTER DATABASE TeaShop_Main SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TeaShop_Main;
END
GO

CREATE DATABASE TeaShop_Main COLLATE Ukrainian_CI_AS;
GO

USE TeaShop_Main;
GO

/* ---------- Довідники ---------- */

-- Вид чаю (чорний, зелений, улун, пуер ...)
CREATE TABLE dbo.TeaType (
    id    INT IDENTITY(1,1) NOT NULL,
    name  NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_TeaType      PRIMARY KEY (id),
    CONSTRAINT UQ_TeaType_name UNIQUE (name)
);
GO

-- Працівник магазину
CREATE TABLE dbo.Employee (
    id         INT IDENTITY(1,1) NOT NULL,
    full_name  NVARCHAR(150)     NOT NULL,
    position   NVARCHAR(50)      NOT NULL,
    CONSTRAINT PK_Employee PRIMARY KEY (id)
);
GO

/* ---------- Товар ---------- */

-- Сорт чаю (товар)
CREATE TABLE dbo.Tea (
    id              INT IDENTITY(1,1) NOT NULL,
    name            NVARCHAR(100)     NOT NULL,
    id_type         INT               NOT NULL,
    origin_country  NVARCHAR(50)      NULL,
    price           DECIMAL(10,2)     NOT NULL,
    stock           INT               NOT NULL CONSTRAINT DF_Tea_stock DEFAULT (0),
    CONSTRAINT PK_Tea          PRIMARY KEY (id),
    CONSTRAINT FK_Tea_TeaType  FOREIGN KEY (id_type) REFERENCES dbo.TeaType (id),
    CONSTRAINT CK_Tea_price    CHECK (price > 0),
    CONSTRAINT CK_Tea_stock    CHECK (stock >= 0)
);
GO

/* ---------- Клієнти ---------- */

-- Клієнт магазину
CREATE TABLE dbo.Client (
    id             INT IDENTITY(1,1) NOT NULL,
    full_name      NVARCHAR(150)     NOT NULL,
    phone          NVARCHAR(20)      NOT NULL,
    email          NVARCHAR(100)     NULL,
    registered_at  DATE              NOT NULL CONSTRAINT DF_Client_registered DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_Client       PRIMARY KEY (id),
    CONSTRAINT UQ_Client_phone UNIQUE (phone)
);
GO

-- Email необов'язковий, але якщо вказаний, то унікальний
CREATE UNIQUE INDEX UX_Client_email ON dbo.Client (email) WHERE email IS NOT NULL;
GO

-- Картка лояльності (не більше однієї на клієнта: зв'язок 1:1)
CREATE TABLE dbo.LoyaltyCard (
    id                INT IDENTITY(1,1) NOT NULL,
    id_client         INT               NOT NULL,
    discount_percent  TINYINT           NOT NULL,
    issued_at         DATE              NOT NULL CONSTRAINT DF_LoyaltyCard_issued DEFAULT (CAST(GETDATE() AS DATE)),
    CONSTRAINT PK_LoyaltyCard         PRIMARY KEY (id),
    CONSTRAINT UQ_LoyaltyCard_client  UNIQUE (id_client),
    CONSTRAINT FK_LoyaltyCard_Client  FOREIGN KEY (id_client) REFERENCES dbo.Client (id),
    CONSTRAINT CK_LoyaltyCard_discount CHECK (discount_percent BETWEEN 0 AND 100)
);
GO

/* ---------- Покупки ---------- */

-- Покупка
CREATE TABLE dbo.Purchase (
    id             INT IDENTITY(1,1) NOT NULL,
    id_client      INT               NOT NULL,
    id_employee    INT               NOT NULL,
    purchase_date  DATETIME2(0)      NOT NULL CONSTRAINT DF_Purchase_date DEFAULT (SYSDATETIME()),
    CONSTRAINT PK_Purchase          PRIMARY KEY (id),
    CONSTRAINT FK_Purchase_Client   FOREIGN KEY (id_client)   REFERENCES dbo.Client (id),
    CONSTRAINT FK_Purchase_Employee FOREIGN KEY (id_employee) REFERENCES dbo.Employee (id)
);
GO

-- Позиція покупки: один сорт не може повторюватись у межах однієї покупки.
-- Видалення покупки каскадно видаляє її позиції.
CREATE TABLE dbo.PurchaseItem (
    id_purchase  INT           NOT NULL,
    id_tea       INT           NOT NULL,
    quantity     INT           NOT NULL,
    unit_price   DECIMAL(10,2) NOT NULL,
    CONSTRAINT PK_PurchaseItem          PRIMARY KEY (id_purchase, id_tea),
    CONSTRAINT FK_PurchaseItem_Purchase FOREIGN KEY (id_purchase) REFERENCES dbo.Purchase (id) ON DELETE CASCADE,
    CONSTRAINT FK_PurchaseItem_Tea      FOREIGN KEY (id_tea)      REFERENCES dbo.Tea (id),
    CONSTRAINT CK_PurchaseItem_qty      CHECK (quantity > 0),
    CONSTRAINT CK_PurchaseItem_price    CHECK (unit_price > 0)
);
GO

/* ---------- Дегустації ---------- */

-- Дегустація
CREATE TABLE dbo.Tasting (
    id            INT IDENTITY(1,1) NOT NULL,
    title         NVARCHAR(100)     NOT NULL,
    tasting_date  DATETIME2(0)      NOT NULL,
    id_employee   INT               NOT NULL,
    CONSTRAINT PK_Tasting          PRIMARY KEY (id),
    CONSTRAINT FK_Tasting_Employee FOREIGN KEY (id_employee) REFERENCES dbo.Employee (id)
);
GO

-- Сорти, які пробують на дегустації (M:N)
CREATE TABLE dbo.Tasting_Tea (
    id_tasting  INT NOT NULL,
    id_tea      INT NOT NULL,
    CONSTRAINT PK_Tasting_Tea         PRIMARY KEY (id_tasting, id_tea),
    CONSTRAINT FK_Tasting_Tea_Tasting FOREIGN KEY (id_tasting) REFERENCES dbo.Tasting (id) ON DELETE CASCADE,
    CONSTRAINT FK_Tasting_Tea_Tea     FOREIGN KEY (id_tea)     REFERENCES dbo.Tea (id)
);
GO

-- Клієнти, записані на дегустацію (M:N)
CREATE TABLE dbo.Client_Tasting (
    id_client   INT NOT NULL,
    id_tasting  INT NOT NULL,
    CONSTRAINT PK_Client_Tasting          PRIMARY KEY (id_client, id_tasting),
    CONSTRAINT FK_Client_Tasting_Client   FOREIGN KEY (id_client)  REFERENCES dbo.Client (id),
    CONSTRAINT FK_Client_Tasting_Tasting  FOREIGN KEY (id_tasting) REFERENCES dbo.Tasting (id) ON DELETE CASCADE
);
GO

/* ---------- Індекси за зовнішніми ключами та датами ---------- */

CREATE INDEX IX_Tea_id_type              ON dbo.Tea (id_type);
CREATE INDEX IX_Purchase_id_client       ON dbo.Purchase (id_client);
CREATE INDEX IX_Purchase_id_employee     ON dbo.Purchase (id_employee);
CREATE INDEX IX_Purchase_purchase_date   ON dbo.Purchase (purchase_date);
CREATE INDEX IX_PurchaseItem_id_tea      ON dbo.PurchaseItem (id_tea);
CREATE INDEX IX_Tasting_id_employee      ON dbo.Tasting (id_employee);
CREATE INDEX IX_Tasting_tasting_date     ON dbo.Tasting (tasting_date);
CREATE INDEX IX_Tasting_Tea_id_tea       ON dbo.Tasting_Tea (id_tea);
CREATE INDEX IX_Client_Tasting_id_tasting ON dbo.Client_Tasting (id_tasting);
GO

PRINT N'БД TeaShop_Main створено: 10 таблиць.';
GO



USE master;
GO

IF DB_ID(N'TeaShop_Reports') IS NOT NULL
BEGIN
    ALTER DATABASE TeaShop_Reports SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
    DROP DATABASE TeaShop_Reports;
END
GO

CREATE DATABASE TeaShop_Reports COLLATE Ukrainian_CI_AS;
GO

USE TeaShop_Reports;
GO


CREATE TABLE dbo.TeaType (
    id    INT           NOT NULL,
    name  NVARCHAR(50)  NOT NULL,
    CONSTRAINT PK_TeaType PRIMARY KEY (id)
);
GO

CREATE TABLE dbo.Tea (
    id       INT           NOT NULL,
    name     NVARCHAR(100) NOT NULL,
    id_type  INT           NOT NULL,
    CONSTRAINT PK_Tea         PRIMARY KEY (id),
    CONSTRAINT FK_Tea_TeaType FOREIGN KEY (id_type) REFERENCES dbo.TeaType (id)
);
GO
CREATE TABLE dbo.Client (
    id                INT           NOT NULL,
    full_name         NVARCHAR(150) NOT NULL,
    discount_percent  TINYINT       NOT NULL CONSTRAINT DF_Client_discount DEFAULT (0),
    CONSTRAINT PK_Client          PRIMARY KEY (id),
    CONSTRAINT CK_Client_discount CHECK (discount_percent BETWEEN 0 AND 100)
);
GO

CREATE TABLE dbo.Purchase (
    id             INT          NOT NULL,
    id_client      INT          NOT NULL,
    purchase_date  DATETIME2(0) NOT NULL,
    CONSTRAINT PK_Purchase        PRIMARY KEY (id),
    CONSTRAINT FK_Purchase_Client FOREIGN KEY (id_client) REFERENCES dbo.Client (id)
);
GO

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

CREATE TABLE dbo.Tasting (
    id            INT           NOT NULL,
    title         NVARCHAR(100) NOT NULL,
    tasting_date  DATETIME2(0)  NOT NULL,
    CONSTRAINT PK_Tasting PRIMARY KEY (id)
);
GO

CREATE TABLE dbo.Tasting_Tea (
    id_tasting  INT NOT NULL,
    id_tea      INT NOT NULL,
    CONSTRAINT PK_Tasting_Tea         PRIMARY KEY (id_tasting, id_tea),
    CONSTRAINT FK_Tasting_Tea_Tasting FOREIGN KEY (id_tasting) REFERENCES dbo.Tasting (id) ON DELETE CASCADE,
    CONSTRAINT FK_Tasting_Tea_Tea     FOREIGN KEY (id_tea)     REFERENCES dbo.Tea (id)
);
GO

CREATE TABLE dbo.Client_Tasting (
    id_client   INT NOT NULL,
    id_tasting  INT NOT NULL,
    CONSTRAINT PK_Client_Tasting         PRIMARY KEY (id_client, id_tasting),
    CONSTRAINT FK_Client_Tasting_Client  FOREIGN KEY (id_client)  REFERENCES dbo.Client (id),
    CONSTRAINT FK_Client_Tasting_Tasting FOREIGN KEY (id_tasting) REFERENCES dbo.Tasting (id) ON DELETE CASCADE
);
GO

CREATE INDEX IX_Tea_id_type               ON dbo.Tea (id_type);
CREATE INDEX IX_Purchase_id_client        ON dbo.Purchase (id_client);
CREATE INDEX IX_Purchase_purchase_date    ON dbo.Purchase (purchase_date);
CREATE INDEX IX_PurchaseItem_id_tea       ON dbo.PurchaseItem (id_tea);
CREATE INDEX IX_Tasting_tasting_date      ON dbo.Tasting (tasting_date);
CREATE INDEX IX_Tasting_Tea_id_tea        ON dbo.Tasting_Tea (id_tea);
CREATE INDEX IX_Client_Tasting_id_tasting ON dbo.Client_Tasting (id_tasting);
GO

PRINT N'БД TeaShop_Reports створено: 8 таблиць.';
GO

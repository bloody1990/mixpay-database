-- Ledger, notifications, compliance cases, webhook subscriptions

USE MixPay;
GO

IF OBJECT_ID('dbo.LedgerAccounts', 'U') IS NULL
CREATE TABLE dbo.LedgerAccounts (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId    UNIQUEIDENTIFIER NOT NULL,
    AccountType NVARCHAR(32)     NOT NULL,
    Currency    NVARCHAR(16)     NOT NULL,
    Balance     DECIMAL(28,12)   NOT NULL DEFAULT 0,
    CreatedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.LedgerEntries', 'U') IS NULL
CREATE TABLE dbo.LedgerEntries (
    Id            UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    AccountId     UNIQUEIDENTIFIER NOT NULL,
    TransferId    UNIQUEIDENTIFIER NULL,
    EntryType     NVARCHAR(32)     NOT NULL,
    Amount        DECIMAL(28,12)   NOT NULL,
    BalanceAfter  DECIMAL(28,12)   NOT NULL,
    Reference     NVARCHAR(128)    NULL,
    CreatedAt     DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_LedgerEntries_Accounts FOREIGN KEY (AccountId) REFERENCES dbo.LedgerAccounts(Id)
);
GO

IF OBJECT_ID('dbo.WebhookSubscriptions', 'U') IS NULL
CREATE TABLE dbo.WebhookSubscriptions (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId    UNIQUEIDENTIFIER NOT NULL,
    Url         NVARCHAR(500)    NOT NULL,
    EventTypes  NVARCHAR(500)    NOT NULL,
    SecretHash  NVARCHAR(128)    NOT NULL,
    Active      BIT              NOT NULL DEFAULT 1,
    CreatedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.WebhookDeliveries', 'U') IS NULL
CREATE TABLE dbo.WebhookDeliveries (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    SubscriptionId  UNIQUEIDENTIFIER NOT NULL,
    EventType       NVARCHAR(64)     NOT NULL,
    PayloadJson     NVARCHAR(MAX)    NOT NULL,
    Status          NVARCHAR(32)     NOT NULL DEFAULT 'pending',
    AttemptCount    INT              NOT NULL DEFAULT 0,
    LastAttemptAt   DATETIME2        NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_WebhookDeliveries_Subscriptions FOREIGN KEY (SubscriptionId) REFERENCES dbo.WebhookSubscriptions(Id)
);
GO

IF OBJECT_ID('dbo.ComplianceCases', 'U') IS NULL
CREATE TABLE dbo.ComplianceCases (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId    UNIQUEIDENTIFIER NOT NULL,
    CaseType    NVARCHAR(64)     NOT NULL,
    Status      NVARCHAR(32)     NOT NULL DEFAULT 'open',
    RiskScore   INT              NULL,
    Notes       NVARCHAR(MAX)    NULL,
    OpenedAt    DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    ClosedAt    DATETIME2        NULL
);
GO

IF OBJECT_ID('dbo.PriceFeedSnapshots', 'U') IS NULL
CREATE TABLE dbo.PriceFeedSnapshots (
    Id           UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    TokenId      UNIQUEIDENTIFIER NOT NULL,
    Source       NVARCHAR(32)     NOT NULL,
    PriceUsd     DECIMAL(28,12)   NOT NULL,
    CapturedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

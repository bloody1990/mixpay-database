-- Auth, audit, wallet, and exchange credential tables

USE MixPay;
GO

IF OBJECT_ID('dbo.ApiKeys', 'U') IS NULL
CREATE TABLE dbo.ApiKeys (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId    UNIQUEIDENTIFIER NOT NULL,
    KeyPrefix   NVARCHAR(16)     NOT NULL,
    KeyHash     NVARCHAR(128)    NOT NULL,
    Scopes      NVARCHAR(256)    NOT NULL DEFAULT 'payments:read,payments:write',
    Revoked     BIT              NOT NULL DEFAULT 0,
    CreatedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    LastUsedAt  DATETIME2        NULL,
    CONSTRAINT FK_ApiKeys_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id)
);
GO

IF OBJECT_ID('dbo.AdminUsers', 'U') IS NULL
CREATE TABLE dbo.AdminUsers (
    Id           UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    Email        NVARCHAR(320)    NOT NULL UNIQUE,
    PasswordHash NVARCHAR(128)    NOT NULL,
    Role         NVARCHAR(32)     NOT NULL DEFAULT 'support',
    Active       BIT              NOT NULL DEFAULT 1,
    CreatedAt    DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.WalletConnections', 'U') IS NULL
CREATE TABLE dbo.WalletConnections (
    Id        UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId  UNIQUEIDENTIFIER NOT NULL,
    Provider  NVARCHAR(32)     NOT NULL,
    Address   NVARCHAR(128)    NOT NULL,
    Label     NVARCHAR(200)    NOT NULL,
    ChainId   INT              NOT NULL DEFAULT 1,
    Active    BIT              NOT NULL DEFAULT 1,
    CreatedAt DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.ExchangeCredentials', 'U') IS NULL
CREATE TABLE dbo.ExchangeCredentials (
    Id             UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId       UNIQUEIDENTIFIER NOT NULL,
    Provider       NVARCHAR(64)     NOT NULL,
    ApiKeyVaultRef NVARCHAR(200)    NOT NULL,
    Active         BIT              NOT NULL DEFAULT 1,
    CreatedAt      DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.AuditEvents', 'U') IS NULL
CREATE TABLE dbo.AuditEvents (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    RequestId   NVARCHAR(64)     NULL,
    EventType   NVARCHAR(128)    NOT NULL,
    ClientId    NVARCHAR(64)     NOT NULL,
    PayloadJson NVARCHAR(MAX)    NOT NULL,
    OccurredAt  DATETIME2        NOT NULL
);
GO

IF OBJECT_ID('dbo.ExportJobs', 'U') IS NULL
CREATE TABLE dbo.ExportJobs (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId    NVARCHAR(64)     NOT NULL,
    Status      NVARCHAR(32)     NOT NULL DEFAULT 'pending',
    DownloadUrl NVARCHAR(500)    NULL,
    CreatedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

-- Demo API key: mpay_dev_acme_demo_key_2026 (prefix: mpay_dev)
-- BCrypt hash generated for mock; re-hash in prod pipelines
IF NOT EXISTS (SELECT 1 FROM dbo.ApiKeys)
BEGIN
    INSERT INTO dbo.ApiKeys (Id, ClientId, KeyPrefix, KeyHash, Scopes) VALUES
    ('aaaaaaaa-aaaa-aaaa-aaaa-aaaaaaaaaaaa',
     '11111111-1111-1111-1111-111111111111',
     'mpay_dev',
     '$2a$11$XK5xJ5Y5Y5Y5Y5Y5Y5Y5YuJ5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y',
     'payments:read,payments:write');
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.AdminUsers)
BEGIN
    INSERT INTO dbo.AdminUsers (Id, Email, PasswordHash, Role) VALUES
    ('bbbbbbbb-bbbb-bbbb-bbbb-bbbbbbbbbbbb',
     'ops@mixpay.io',
     '$2a$11$XK5xJ5Y5Y5Y5Y5Y5Y5Y5YuJ5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y5Y',
     'admin');
END
GO

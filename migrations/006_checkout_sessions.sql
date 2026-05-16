-- Checkout sessions + integration auth state (payer-facing flow)

IF OBJECT_ID('dbo.CheckoutSessions', 'U') IS NULL
CREATE TABLE dbo.CheckoutSessions (
    Id                  UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    PaymentLinkId       UNIQUEIDENTIFIER NOT NULL,
    ClientId            UNIQUEIDENTIFIER NOT NULL,
    PayerAmount         NVARCHAR(32)     NOT NULL,
    PayerCurrency       NVARCHAR(10)     NOT NULL,
    Status              NVARCHAR(32)     NOT NULL DEFAULT 'amount_selected',
  -- amount_selected | integration_selected | auth_in_progress | auth_complete | confirmed | failed | expired
    SelectedIntegration NVARCHAR(64)     NULL,
    IntegrationType     NVARCHAR(32)     NULL,
    AuthStateJson       NVARCHAR(MAX)    NULL,
    ProxyRouteId        NVARCHAR(64)     NULL,
    TransferId          UNIQUEIDENTIFIER NULL,
    CreatedAt           DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAt           DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_CheckoutSessions_PaymentLinks FOREIGN KEY (PaymentLinkId) REFERENCES dbo.PaymentLinks(Id),
    CONSTRAINT FK_CheckoutSessions_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id)
);
GO

IF OBJECT_ID('dbo.IntegrationCatalog', 'U') IS NULL
CREATE TABLE dbo.IntegrationCatalog (
    Id              NVARCHAR(64)     NOT NULL PRIMARY KEY,
    DisplayName     NVARCHAR(128)    NOT NULL,
    Category        NVARCHAR(32)     NOT NULL, -- exchange | wallet | custody
    LogoUrl         NVARCHAR(500)    NULL,
    AuthFlowType    NVARCHAR(32)     NOT NULL, -- oauth | api_key | wallet_connect | custodian
    AuthStepsJson   NVARCHAR(MAX)    NOT NULL,
    RequiresProxy   BIT              NOT NULL DEFAULT 0,
    Active          BIT              NOT NULL DEFAULT 1,
    SortOrder       INT              NOT NULL DEFAULT 100
);
GO

IF NOT EXISTS (SELECT 1 FROM dbo.IntegrationCatalog WHERE Id = 'binance')
INSERT INTO dbo.IntegrationCatalog (Id, DisplayName, Category, AuthFlowType, AuthStepsJson, RequiresProxy, SortOrder) VALUES
('binance', 'Binance', 'exchange', 'api_key',
 '[{"step":"redirect","label":"Open Binance authorize","urlTemplate":"/checkout/auth/binance/redirect"},{"step":"poll","label":"Waiting for API key approval","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"},{"step":"confirm","label":"Confirm withdrawal permission"}]',
 1, 10),
('coinbase', 'Coinbase', 'exchange', 'oauth',
 '[{"step":"redirect","label":"Sign in with Coinbase","urlTemplate":"/checkout/auth/coinbase/redirect"},{"step":"poll","label":"Completing OAuth","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"},{"step":"confirm","label":"Review account"}]',
 1, 20),
('metamask', 'MetaMask', 'wallet', 'wallet_connect',
 '[{"step":"client","label":"Connect wallet in browser"},{"step":"sign","label":"Sign payment message"},{"step":"poll","label":"Broadcasting transaction","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"}]',
 0, 30),
('kraken', 'Kraken', 'exchange', 'api_key',
 '[{"step":"redirect","label":"Kraken API permissions"},{"step":"poll","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"}]',
 1, 40),
('fireblocks', 'Fireblocks', 'custody', 'custodian',
 '[{"step":"poll","label":"Custody policy approval","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"}]',
 0, 50),
('walletconnect', 'WalletConnect', 'wallet', 'wallet_connect',
 '[{"step":"qr","label":"Scan QR with mobile wallet"},{"step":"poll","pollEndpoint":"/v1/checkout/sessions/{sessionId}/auth/poll"}]',
 0, 35);
GO

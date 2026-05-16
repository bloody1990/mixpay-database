-- Token catalog, conversion pairs, fee configuration, and rich metadata

USE MixPay;
GO

IF OBJECT_ID('dbo.Blockchains', 'U') IS NULL
CREATE TABLE dbo.Blockchains (
    Id              INT              NOT NULL PRIMARY KEY,
    Name            NVARCHAR(64)     NOT NULL,
    ShortName       NVARCHAR(16)     NOT NULL,
    ChainType       NVARCHAR(32)     NOT NULL, -- evm | utxo | solana | cosmos
    NativeSymbol    NVARCHAR(16)     NOT NULL,
    ExplorerUrl     NVARCHAR(300)    NULL,
    RpcEndpointRef  NVARCHAR(200)    NULL,     -- Key Vault ref
    Confirmations   INT              NOT NULL DEFAULT 12,
    Active          BIT              NOT NULL DEFAULT 1,
    LogoUrl         NVARCHAR(500)    NULL,
    BrandColorHex   NVARCHAR(7)      NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.Tokens', 'U') IS NULL
CREATE TABLE dbo.Tokens (
    Id                  UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    Symbol              NVARCHAR(16)     NOT NULL,
    Name                NVARCHAR(128)    NOT NULL,
    BlockchainId        INT              NOT NULL,
    ContractAddress     NVARCHAR(128)    NULL,
    Decimals            INT              NOT NULL DEFAULT 18,
    TokenStandard       NVARCHAR(32)     NULL,  -- native | erc20 | spl | trc20
    CoingeckoId         NVARCHAR(64)     NULL,
    CmcId               INT              NULL,
    IsStablecoin        BIT              NOT NULL DEFAULT 0,
    IsFiatPegged        BIT              NOT NULL DEFAULT 0,
    PegCurrency         NVARCHAR(8)      NULL,
    MinTransferAmount   NVARCHAR(32)     NULL,
    MaxTransferAmount   NVARCHAR(32)     NULL,
    RiskTier            NVARCHAR(16)     NOT NULL DEFAULT 'standard', -- standard | elevated | restricted
    ListingStatus       NVARCHAR(16)     NOT NULL DEFAULT 'listed',    -- listed | delisted | pending
  PrimaryLogoUrl      NVARCHAR(500)    NULL,
    IconSvgUrl          NVARCHAR(500)    NULL,
    MetadataJson        NVARCHAR(MAX)    NULL,
    CreatedAt           DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    UpdatedAt           DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_Tokens_Blockchains FOREIGN KEY (BlockchainId) REFERENCES dbo.Blockchains(Id),
    CONSTRAINT UQ_Tokens_Chain_Contract UNIQUE (BlockchainId, ContractAddress)
);
GO

IF OBJECT_ID('dbo.TokenImages', 'U') IS NULL
CREATE TABLE dbo.TokenImages (
    Id          UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    TokenId     UNIQUEIDENTIFIER NOT NULL,
    Variant     NVARCHAR(32)     NOT NULL, -- logo_32 | logo_64 | logo_128 | logo_256 | banner
    Url         NVARCHAR(500)    NOT NULL,
    CdnPath     NVARCHAR(300)    NULL,
    MimeType    NVARCHAR(64)     NOT NULL DEFAULT 'image/png',
    Width       INT              NULL,
    Height      INT              NULL,
    Sha256      NVARCHAR(64)     NULL,
  IsPrimary   BIT              NOT NULL DEFAULT 0,
    UploadedAt  DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_TokenImages_Tokens FOREIGN KEY (TokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.TokenPriceSnapshots', 'U') IS NULL
CREATE TABLE dbo.TokenPriceSnapshots (
    Id           UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    TokenId      UNIQUEIDENTIFIER NOT NULL,
    QuoteCurrency NVARCHAR(8)     NOT NULL DEFAULT 'USD',
    Price        DECIMAL(28,12)   NOT NULL,
    Source       NVARCHAR(32)     NOT NULL, -- coingecko | binance | coinbase | internal
    CapturedAt   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_TokenPriceSnapshots_Tokens FOREIGN KEY (TokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.ClientSupportedTokens', 'U') IS NULL
CREATE TABLE dbo.ClientSupportedTokens (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId        UNIQUEIDENTIFIER NOT NULL,
    TokenId         UNIQUEIDENTIFIER NOT NULL,
    SettlementMode  NVARCHAR(32)     NOT NULL DEFAULT 'direct', -- direct | convert_on_receipt
    DisplayOrder    INT              NOT NULL DEFAULT 0,
    MinAmount       NVARCHAR(32)     NULL,
    MaxAmount       NVARCHAR(32)     NULL,
    Enabled         BIT              NOT NULL DEFAULT 1,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_ClientSupportedTokens_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id),
    CONSTRAINT FK_ClientSupportedTokens_Tokens FOREIGN KEY (TokenId) REFERENCES dbo.Tokens(Id),
    CONSTRAINT UQ_ClientSupportedTokens UNIQUE (ClientId, TokenId)
);
GO

IF OBJECT_ID('dbo.PayerAcceptedTokens', 'U') IS NULL
CREATE TABLE dbo.PayerAcceptedTokens (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId        UNIQUEIDENTIFIER NOT NULL,
    TokenId         UNIQUEIDENTIFIER NOT NULL,
    SourceType      NVARCHAR(32)     NOT NULL, -- exchange | wallet | any
    SourceProvider  NVARCHAR(64)     NULL,
    Enabled         BIT              NOT NULL DEFAULT 1,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_PayerAcceptedTokens_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id),
    CONSTRAINT FK_PayerAcceptedTokens_Tokens FOREIGN KEY (TokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.ConversionRoutes', 'U') IS NULL
CREATE TABLE dbo.ConversionRoutes (
    Id                  UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    FromTokenId         UNIQUEIDENTIFIER NOT NULL,
    ToTokenId           UNIQUEIDENTIFIER NOT NULL,
    RouteType           NVARCHAR(32)     NOT NULL, -- dex | cex | bridge | internal
    Provider            NVARCHAR(64)     NOT NULL,
    EstimatedDurationSec INT             NOT NULL DEFAULT 120,
    MaxSlippageBps      INT              NOT NULL DEFAULT 50,
    Active              BIT              NOT NULL DEFAULT 1,
    ConfigJson          NVARCHAR(MAX)    NULL,
    CONSTRAINT FK_ConversionRoutes_FromToken FOREIGN KEY (FromTokenId) REFERENCES dbo.Tokens(Id),
    CONSTRAINT FK_ConversionRoutes_ToToken FOREIGN KEY (ToTokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.ConversionQuotes', 'U') IS NULL
CREATE TABLE dbo.ConversionQuotes (
    Id                  UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId            UNIQUEIDENTIFIER NOT NULL,
    PaymentLinkId       UNIQUEIDENTIFIER NULL,
    FromTokenId         UNIQUEIDENTIFIER NOT NULL,
    ToTokenId           UNIQUEIDENTIFIER NOT NULL,
    FromAmount          NVARCHAR(32)     NOT NULL,
    ToAmount            NVARCHAR(32)     NOT NULL,
    ExchangeRate        DECIMAL(28,12)   NOT NULL,
    SlippageBps         INT              NOT NULL,
    RouteId             UNIQUEIDENTIFIER NULL,
    FeeTotalUsd         DECIMAL(18,6)    NOT NULL DEFAULT 0,
    FeeBreakdownJson    NVARCHAR(MAX)    NULL,
    Status              NVARCHAR(32)     NOT NULL DEFAULT 'open', -- open | accepted | expired | executed
    ExpiresAt           DATETIME2        NOT NULL,
    CreatedAt           DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_ConversionQuotes_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id),
    CONSTRAINT FK_ConversionQuotes_FromToken FOREIGN KEY (FromTokenId) REFERENCES dbo.Tokens(Id),
    CONSTRAINT FK_ConversionQuotes_ToToken FOREIGN KEY (ToTokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.FeeSchedules', 'U') IS NULL
CREATE TABLE dbo.FeeSchedules (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    Name            NVARCHAR(128)    NOT NULL,
    Description     NVARCHAR(500)    NULL,
    ScheduleType    NVARCHAR(32)     NOT NULL, -- platform_default | enterprise | promotional
    Currency        NVARCHAR(8)      NOT NULL DEFAULT 'USD',
    Active          BIT              NOT NULL DEFAULT 1,
    EffectiveFrom   DATETIME2        NOT NULL,
    EffectiveTo     DATETIME2        NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME()
);
GO

IF OBJECT_ID('dbo.FeeRules', 'U') IS NULL
CREATE TABLE dbo.FeeRules (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    FeeScheduleId   UNIQUEIDENTIFIER NOT NULL,
    FeeType         NVARCHAR(32)     NOT NULL, -- platform | conversion | network_pass_through | fx_spread
    Calculation     NVARCHAR(32)     NOT NULL, -- percent | flat | tiered | min_max
    RateBps         INT              NULL,
    FlatAmount      DECIMAL(18,6)    NULL,
    MinFee          DECIMAL(18,6)    NULL,
    MaxFee          DECIMAL(18,6)    NULL,
    AppliesToTokenId UNIQUEIDENTIFIER NULL,
    AppliesToBlockchainId INT         NULL,
    TierJson        NVARCHAR(MAX)    NULL,
    Priority        INT              NOT NULL DEFAULT 100,
    CONSTRAINT FK_FeeRules_FeeSchedules FOREIGN KEY (FeeScheduleId) REFERENCES dbo.FeeSchedules(Id)
);
GO

IF OBJECT_ID('dbo.ClientFeeOverrides', 'U') IS NULL
CREATE TABLE dbo.ClientFeeOverrides (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    ClientId        UNIQUEIDENTIFIER NOT NULL,
    FeeScheduleId   UNIQUEIDENTIFIER NULL,
    FeeType         NVARCHAR(32)     NOT NULL,
    RateBps         INT              NULL,
    FlatAmount      DECIMAL(18,6)    NULL,
    WaiveUntil      DATETIME2        NULL,
    Notes           NVARCHAR(500)    NULL,
    CreatedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_ClientFeeOverrides_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id),
    CONSTRAINT FK_ClientFeeOverrides_FeeSchedules FOREIGN KEY (FeeScheduleId) REFERENCES dbo.FeeSchedules(Id)
);
GO

IF OBJECT_ID('dbo.ClientConversionConfig', 'U') IS NULL
CREATE TABLE dbo.ClientConversionConfig (
    ClientId                    UNIQUEIDENTIFIER NOT NULL PRIMARY KEY,
    AutoConvertEnabled          BIT              NOT NULL DEFAULT 1,
    DefaultSettlementTokenId    UNIQUEIDENTIFIER NULL,
    MaxSlippageBps              INT              NOT NULL DEFAULT 75,
    QuoteTtlSeconds             INT              NOT NULL DEFAULT 90,
    AllowCrossChainConversion   BIT              NOT NULL DEFAULT 0,
    PreferredRouteProviders     NVARCHAR(500)    NULL,
    BlockedSourceTokensJson     NVARCHAR(MAX)    NULL,
    UpdatedAt                   DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CONSTRAINT FK_ClientConversionConfig_Clients FOREIGN KEY (ClientId) REFERENCES dbo.Clients(Id),
    CONSTRAINT FK_ClientConversionConfig_DefaultToken FOREIGN KEY (DefaultSettlementTokenId) REFERENCES dbo.Tokens(Id)
);
GO

IF OBJECT_ID('dbo.ConversionExecutions', 'U') IS NULL
CREATE TABLE dbo.ConversionExecutions (
    Id              UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    QuoteId         UNIQUEIDENTIFIER NOT NULL,
    TransferId      UNIQUEIDENTIFIER NULL,
    Status          NVARCHAR(32)     NOT NULL DEFAULT 'pending',
    ExecutedFromAmount NVARCHAR(32)  NOT NULL,
    ExecutedToAmount   NVARCHAR(32)  NOT NULL,
    ProviderRef     NVARCHAR(128)    NULL,
    TxHash          NVARCHAR(128)    NULL,
    StartedAt       DATETIME2        NOT NULL DEFAULT SYSUTCDATETIME(),
    CompletedAt     DATETIME2        NULL,
    CONSTRAINT FK_ConversionExecutions_Quotes FOREIGN KEY (QuoteId) REFERENCES dbo.ConversionQuotes(Id)
);
GO

-- Seed blockchains
IF NOT EXISTS (SELECT 1 FROM dbo.Blockchains)
BEGIN
    INSERT INTO dbo.Blockchains (Id, Name, ShortName, ChainType, NativeSymbol, ExplorerUrl, Confirmations, LogoUrl, BrandColorHex) VALUES
    (1, 'Ethereum', 'ETH', 'evm', 'ETH', 'https://etherscan.io', 12, 'https://cdn.mixpay.io/chains/eth/logo_64.png', '#627EEA'),
    (56, 'BNB Smart Chain', 'BSC', 'evm', 'BNB', 'https://bscscan.com', 15, 'https://cdn.mixpay.io/chains/bsc/logo_64.png', '#F0B90B'),
    (137, 'Polygon', 'MATIC', 'evm', 'MATIC', 'https://polygonscan.com', 128, 'https://cdn.mixpay.io/chains/polygon/logo_64.png', '#8247E5'),
    (42161, 'Arbitrum One', 'ARB', 'evm', 'ETH', 'https://arbiscan.io', 20, 'https://cdn.mixpay.io/chains/arbitrum/logo_64.png', '#28A0F0');
END
GO

-- Seed tokens (abbreviated set)
IF NOT EXISTS (SELECT 1 FROM dbo.Tokens)
BEGIN
    DECLARE @eth UNIQUEIDENTIFIER = 'a1000001-0000-0000-0000-000000000001';
    DECLARE @usdtEth UNIQUEIDENTIFIER = 'a1000002-0000-0000-0000-000000000002';
    DECLARE @usdcEth UNIQUEIDENTIFIER = 'a1000003-0000-0000-0000-000000000003';
    DECLARE @usdtBsc UNIQUEIDENTIFIER = 'a1000004-0000-0000-0000-000000000004';

    INSERT INTO dbo.Tokens (Id, Symbol, Name, BlockchainId, ContractAddress, Decimals, TokenStandard, CoingeckoId, IsStablecoin, IsFiatPegged, PegCurrency, RiskTier, PrimaryLogoUrl, MetadataJson) VALUES
    (@eth, 'ETH', 'Ether', 1, NULL, 18, 'native', 'ethereum', 0, 0, NULL, 'standard', 'https://cdn.mixpay.io/tokens/eth/logo_128.png', '{"tags":["gas","blue-chip"]}'),
    (@usdtEth, 'USDT', 'Tether USD', 1, '0xdAC17F958D2ee523a2206206994597C13D831ec7', 6, 'erc20', 'tether', 1, 1, 'USD', 'standard', 'https://cdn.mixpay.io/tokens/usdt/logo_128.png', '{"issuer":"Tether","attestationUrl":"https://tether.to/transparency"}'),
    (@usdcEth, 'USDC', 'USD Coin', 1, '0xA0b86991c6218b36c1d19D4a2e9Eb0cE3606eB48', 6, 'erc20', 'usd-coin', 1, 1, 'USD', 'standard', 'https://cdn.mixpay.io/tokens/usdc/logo_128.png', '{"issuer":"Circle"}'),
    (@usdtBsc, 'USDT', 'Tether USD (BSC)', 56, '0x55d398326f99059fF775485246999027B3197955', 18, 'erc20', 'tether', 1, 1, 'USD', 'standard', 'https://cdn.mixpay.io/tokens/usdt-bsc/logo_128.png', '{"bridgeRisk":"elevated"}');

    INSERT INTO dbo.TokenImages (TokenId, Variant, Url, Width, Height, IsPrimary) VALUES
    (@usdtEth, 'logo_32', 'https://cdn.mixpay.io/tokens/usdt/logo_32.png', 32, 32, 0),
    (@usdtEth, 'logo_128', 'https://cdn.mixpay.io/tokens/usdt/logo_128.png', 128, 128, 1),
    (@usdtEth, 'logo_256', 'https://cdn.mixpay.io/tokens/usdt/logo_256.png', 256, 256, 0),
    (@usdcEth, 'logo_128', 'https://cdn.mixpay.io/tokens/usdc/logo_128.png', 128, 128, 1);

    INSERT INTO dbo.TokenPriceSnapshots (TokenId, Price, Source) VALUES
    (@eth, 2450.120000000000, 'coingecko'),
    (@usdtEth, 1.000100000000, 'coingecko'),
    (@usdcEth, 0.999900000000, 'coingecko');
END
GO

-- Demo merchant accepts USDC only; payers may send USDT/ETH/USDC
IF NOT EXISTS (SELECT 1 FROM dbo.ClientSupportedTokens)
BEGIN
    DECLARE @clientId UNIQUEIDENTIFIER = '11111111-1111-1111-1111-111111111111';
    DECLARE @usdc UNIQUEIDENTIFIER = 'a1000003-0000-0000-0000-000000000003';

    INSERT INTO dbo.ClientSupportedTokens (ClientId, TokenId, SettlementMode, DisplayOrder) VALUES
    (@clientId, @usdc, 'direct', 1);

    INSERT INTO dbo.PayerAcceptedTokens (ClientId, TokenId, SourceType, SourceProvider) VALUES
    (@clientId, 'a1000001-0000-0000-0000-000000000001', 'wallet', 'metamask'),
    (@clientId, 'a1000002-0000-0000-0000-000000000002', 'exchange', 'binance'),
    (@clientId, @usdc, 'any', NULL);

    INSERT INTO dbo.ClientConversionConfig (ClientId, AutoConvertEnabled, DefaultSettlementTokenId, MaxSlippageBps, QuoteTtlSeconds, AllowCrossChainConversion) VALUES
    (@clientId, 1, @usdc, 75, 90, 0);
END
GO

IF NOT EXISTS (SELECT 1 FROM dbo.FeeSchedules)
BEGIN
    DECLARE @scheduleId UNIQUEIDENTIFIER = 'f1000001-0000-0000-0000-000000000001';
    INSERT INTO dbo.FeeSchedules (Id, Name, Description, ScheduleType, EffectiveFrom) VALUES
    (@scheduleId, 'Platform Default 2026', 'Standard SMB pricing', 'platform_default', '2026-01-01');

    INSERT INTO dbo.FeeRules (FeeScheduleId, FeeType, Calculation, RateBps, MinFee, MaxFee, Priority) VALUES
    (@scheduleId, 'platform', 'percent', 80, 0.25, 100.00, 10),
    (@scheduleId, 'conversion', 'percent', 35, 0.10, 50.00, 20),
    (@scheduleId, 'fx_spread', 'percent', 15, NULL, NULL, 30),
    (@scheduleId, 'network_pass_through', 'flat', NULL, NULL, NULL, 100);
END
GO

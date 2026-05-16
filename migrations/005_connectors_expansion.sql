-- 005: expanded exchange + custody connector seed data (dev demo client)

DECLARE @clientId UNIQUEIDENTIFIER = '11111111-1111-1111-1111-111111111111';

IF NOT EXISTS (SELECT 1 FROM dbo.Connections WHERE Provider = 'kraken')
INSERT INTO dbo.Connections (Id, ClientId, Type, Provider, Label) VALUES
    ('a1000001-0000-0000-0000-000000000001', @clientId, 'exchange', 'kraken', 'Acme Kraken'),
    ('a1000002-0000-0000-0000-000000000002', @clientId, 'exchange', 'okx', 'Acme OKX'),
    ('a1000003-0000-0000-0000-000000000003', @clientId, 'exchange', 'gemini', 'Acme Gemini'),
    ('a1000004-0000-0000-0000-000000000004', @clientId, 'exchange', 'bitstamp', 'Acme Bitstamp'),
    ('a1000005-0000-0000-0000-000000000005', @clientId, 'exchange', 'bybit', 'Acme Bybit'),
    ('a1000006-0000-0000-0000-000000000006', @clientId, 'exchange', 'kucoin', 'Acme KuCoin'),
    ('a1000007-0000-0000-0000-000000000007', @clientId, 'exchange', 'gateio', 'Acme Gate.io'),
    ('a1000008-0000-0000-0000-000000000008', @clientId, 'custody', 'fireblocks', 'Acme Fireblocks Treasury'),
    ('a1000009-0000-0000-0000-000000000009', @clientId, 'custody', 'copper', 'Acme Copper ClearLoop'),
    ('a100000a-0000-0000-0000-00000000000a', @clientId, 'custody', 'bitgo', 'Acme BitGo Warm'),
    ('a100000b-0000-0000-0000-00000000000b', @clientId, 'custody', 'anchorage', 'Acme Anchorage Digital'),
    ('a100000c-0000-0000-0000-00000000000c', @clientId, 'wallet', 'safe', 'Acme Gnosis Safe Ops');
GO

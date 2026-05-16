-- MixPay Azure SQL schema
-- Run against Azure SQL Database or local SQL Server 2022
-- Migration 001: Initial schema (June 2022)
-- Applied after the MongoDB → MSSQL migration (ADR-005)
-- Note: some names reflect B2C-era thinking that survived the pivot.

CREATE TABLE clients (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    name NVARCHAR(256) NOT NULL,
    email NVARCHAR(256) NOT NULL,
    merchant_tier NVARCHAR(50) NOT NULL DEFAULT 'smb', -- smb | growth | enterprise
    status NVARCHAR(50) NOT NULL DEFAULT 'active',
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    updated_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

CREATE UNIQUE INDEX ix_clients_email ON clients(email);

CREATE TABLE api_keys (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    key_hash NVARCHAR(256) NOT NULL,
    label NVARCHAR(128) NULL,
    is_active BIT NOT NULL DEFAULT 1,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    last_used_at DATETIME2 NULL
);

CREATE INDEX ix_api_keys_client_id ON api_keys(client_id);
CREATE INDEX ix_api_keys_key_hash ON api_keys(key_hash);

-- Originally called "invoices" — B2C name that leaked into B2B.
-- Renamed to "transfers" in migration 007.
-- invoice_id was an INT until Oct 2023 — see migration 007 comments.
CREATE TABLE invoices (
    id INT NOT NULL PRIMARY KEY IDENTITY(1,1),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    payer_address NVARCHAR(128) NULL,
    recipient_address NVARCHAR(128) NULL,
    amount NVARCHAR(64) NOT NULL,
    asset NVARCHAR(20) NOT NULL,
    status NVARCHAR(50) NOT NULL DEFAULT 'pending',
    external_ref NVARCHAR(256) NULL,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    updated_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

CREATE INDEX ix_invoices_client_id ON invoices(client_id);
CREATE INDEX ix_invoices_status ON invoices(status);

CREATE TABLE payment_links (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    amount NVARCHAR(64) NOT NULL,
    currency NVARCHAR(20) NOT NULL,
    description NVARCHAR(512) NULL,
    status NVARCHAR(50) NOT NULL DEFAULT 'active',
    checkout_url NVARCHAR(512) NULL,
    expires_at DATETIME2 NULL,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

CREATE INDEX ix_payment_links_client_id ON payment_links(client_id);
CREATE INDEX ix_payment_links_status ON payment_links(status);

-- Basic merchant fee config — flat rate only in v1.
-- Deprecated in migration 015 (fee engine v2).
-- Still exists in DB but should not be used — see INC-067 and technical-debt-register.
CREATE TABLE merchant_fee_configs (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    flat_rate_bps INT NOT NULL DEFAULT 50,
    minimum_fee_usd DECIMAL(10, 4) NOT NULL DEFAULT 0.10,
    maximum_fee_usd DECIMAL(10, 4) NULL,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    updated_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

CREATE UNIQUE INDEX ix_merchant_fee_configs_client_id ON merchant_fee_configs(client_id);

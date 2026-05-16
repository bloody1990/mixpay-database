-- Migration 015: Fee Engine v2
-- January 2026 — shipped with fee engine v2 (blog/internal/fee-engine-v2-launch.md)
--
-- IMPORTANT: This migration was missing client_fee_overrides data for enterprise clients
-- whose configurations were stored in enterprise_billing_agreements (a manually-created table
-- from 2023 that was outside the EF Core migration path).
-- This caused INC-067 — see incident report for details.
-- The backfill was done manually in February 2026.
--
-- Lesson: any table created outside EF Core migrations is invisible to migration scripts.
-- All schema changes MUST go through EF Core from this point forward.

-- Tier definitions (not per-client — these are global tiers)
CREATE TABLE fee_tiers (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    name NVARCHAR(64) NOT NULL,         -- e.g., "smb-standard", "growth", "enterprise"
    rate_bps INT NOT NULL,              -- basis points (50 = 0.5%)
    monthly_volume_min_usd DECIMAL(20, 2) NULL,
    monthly_volume_max_usd DECIMAL(20, 2) NULL,
    minimum_fee_usd DECIMAL(10, 4) NOT NULL DEFAULT 0.10,
    maximum_fee_usd DECIMAL(10, 4) NULL,
    is_active BIT NOT NULL DEFAULT 1,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

INSERT INTO fee_tiers (id, name, rate_bps, monthly_volume_min_usd, monthly_volume_max_usd, minimum_fee_usd, maximum_fee_usd)
VALUES
    (NEWID(), 'smb-standard',   50, NULL,     10000,  0.10, 500.00),
    (NEWID(), 'growth',         35, 10000,    100000, 0.10, 350.00),
    (NEWID(), 'enterprise',     20, 100000,   NULL,   0.10, NULL),
    (NEWID(), 'pilot-zero-fee',  0, NULL,     NULL,   0.00, 0.00);

-- Per-client fee overrides — allows deviation from tier defaults
-- NOTE: client_fee_overrides was NOT included in the data backfill from merchant_fee_configs
-- for 8 enterprise clients. That was the root cause of INC-067.
CREATE TABLE client_fee_overrides (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    fee_tier_id UNIQUEIDENTIFIER NULL REFERENCES fee_tiers(id),

    -- If set, these override the tier's values for this specific client
    custom_rate_bps INT NULL,
    custom_minimum_fee_usd DECIMAL(10, 4) NULL,
    custom_maximum_fee_usd DECIMAL(10, 4) NULL,

    -- Token-specific overrides (e.g., lower fees for USDC payments)
    token_symbol NVARCHAR(20) NULL,

    effective_from DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    effective_to DATETIME2 NULL,  -- NULL means no end date

    notes NVARCHAR(512) NULL,     -- why this override exists (for audit)
    created_by NVARCHAR(128) NULL, -- which admin set this
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE()
);

CREATE UNIQUE INDEX ix_client_fee_overrides_client_token
    ON client_fee_overrides(client_id, token_symbol)
    WHERE token_symbol IS NOT NULL;

CREATE INDEX ix_client_fee_overrides_client_id ON client_fee_overrides(client_id);

-- Add fee_tier_id FK to clients for default tier assignment
ALTER TABLE clients ADD fee_tier_id UNIQUEIDENTIFIER NULL REFERENCES fee_tiers(id);

-- Set default tier for existing clients based on current merchant_fee_configs
-- (SMB gets smb-standard, enterprise gets enterprise tier)
UPDATE clients
SET fee_tier_id = (SELECT id FROM fee_tiers WHERE name = 'smb-standard')
WHERE merchant_tier = 'smb';

UPDATE clients
SET fee_tier_id = (SELECT id FROM fee_tiers WHERE name = 'growth')
WHERE merchant_tier = 'growth';

UPDATE clients
SET fee_tier_id = (SELECT id FROM fee_tiers WHERE name = 'enterprise')
WHERE merchant_tier = 'enterprise';

-- The enterprise_billing_agreements table (created manually in 2023, NOT in EF) should also
-- have been migrated here. It was not. That is INC-067.
-- Backfill script run 2026-02-21 — see finance/credits-2026-02.xlsx for details.

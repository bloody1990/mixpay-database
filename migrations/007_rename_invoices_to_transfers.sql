-- Migration 007: Rename invoices → transfers, convert ID from INT to GUID
-- October 2023
--
-- invoice_id was an INT (IDENTITY) until this migration.
-- INT IDs were a bad choice for distributed systems:
--   1. Sequential IDs are enumerable — security issue (not severe but not great)
--   2. Multi-region expansion would require ID coordination
--   3. The idempotency check in INC-041 would have worked better with UUIDs
--      (we could have used the transfer UUID as the Binance clientOrderId directly)
-- Using UNIQUEIDENTIFIER from this point forward, consistent with other tables.

-- Step 1: Create new transfers table with GUID primary key
CREATE TABLE transfers (
    id UNIQUEIDENTIFIER NOT NULL PRIMARY KEY DEFAULT NEWID(),
    client_id UNIQUEIDENTIFIER NOT NULL REFERENCES clients(id),
    payment_link_id UNIQUEIDENTIFIER NULL REFERENCES payment_links(id),

    -- From invoices
    payer_address NVARCHAR(128) NULL,
    destination_address NVARCHAR(128) NULL, -- renamed from recipient_address
    amount NVARCHAR(64) NOT NULL,
    asset NVARCHAR(20) NOT NULL,
    status NVARCHAR(50) NOT NULL DEFAULT 'pending',
    external_ref NVARCHAR(256) NULL,

    -- New columns added in this migration
    integration_id NVARCHAR(128) NULL,       -- e.g. "binance:coinbase-withdrawal"
    integration_type NVARCHAR(50) NULL,      -- exchange | custody | wallet
    proxy_route_id NVARCHAR(128) NULL,       -- from checkout-orchestrator proxy
    request_id NVARCHAR(128) NOT NULL DEFAULT NEWID(), -- idempotency key from client

    failure_reason NVARCHAR(512) NULL,
    created_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    updated_at DATETIME2 NOT NULL DEFAULT GETUTCDATE(),
    completed_at DATETIME2 NULL
);

CREATE INDEX ix_transfers_client_id ON transfers(client_id);
CREATE INDEX ix_transfers_status ON transfers(status);
CREATE INDEX ix_transfers_payment_link_id ON transfers(payment_link_id);
CREATE INDEX ix_transfers_external_ref ON transfers(external_ref);
CREATE UNIQUE INDEX ix_transfers_request_id ON transfers(request_id);

-- Step 2: Migrate data from invoices to transfers
INSERT INTO transfers (
    id, client_id, payer_address, destination_address,
    amount, asset, status, external_ref,
    created_at, updated_at
)
SELECT
    NEWID(),
    client_id,
    payer_address,
    recipient_address,
    amount,
    asset,
    status,
    external_ref,
    created_at,
    updated_at
FROM invoices;

-- Step 3: Rename old table (not dropping yet — keep for 30 days in case of rollback)
EXEC sp_rename 'invoices', 'invoices_deprecated_20231001';

-- Note: invoices_deprecated_20231001 should be dropped after 30 days.
-- TODO: drop this table — Viktor (as of 2026, still exists, see technical-debt-register)

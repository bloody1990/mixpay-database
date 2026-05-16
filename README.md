# MixPay Database

Azure SQL migrations in `migrations/`. These are reference files for DBA context — application migrations are managed by EF Core.

## Migration numbering

| Migration | Description | Date | Notes |
|-----------|-------------|------|-------|
| 001 | Initial schema (clients, api_keys, invoices, payment_links) | 2022-06 | Post-MongoDB |
| 002–006 | Minor additions (not tracked here) | 2022 | — |
| 007 | Rename invoices → transfers, INT→GUID primary key | 2023-10 | See INC-041 context |
| 008 | webhook_endpoints table | 2023-11 | Notifications service |
| 009 | tokens, blockchains tables | 2023-12 | Token catalog |
| 010 | exchange_connections table | 2024-01 | Connector auth state |
| 011 | conversion_quotes table | 2024-03 | Conversion v1 |
| 012 | checkout_sessions table | 2024-06 | Orchestrator integration |
| 013 | audit_events table | 2024-08 | SOC 2 Type II prep |
| 014 | compliance_cases FK | 2025-03 | Compliance service |
| 015 | Fee engine v2 (fee_tiers, client_fee_overrides) | 2026-01 | See INC-067 |
| 016 | Drop invoices_deprecated_20231001 | planned | Viktor — not done yet |
| 017 | travel_rule_records table | 2026-Q3 | planned — Elena |

## Notes

- Do NOT run these SQL files directly in production. Use EF Core migrations via the deployment pipeline.
- `enterprise_billing_agreements` table exists in prod but is NOT in EF migrations — created manually in 2023. Root cause of INC-067. Deprecated Feb 2026.
- Migration 016 (drop deprecated invoices table) is tracked in technical-debt-register.md as TD item.

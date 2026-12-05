# Catalog purchase backend

Deployed Edge Function: `catalog-purchase`, version 1, ACTIVE, JWT verification enabled.

Endpoint: `https://svnhtntphdbmcyshrcgk.supabase.co/functions/v1/catalog-purchase`

POST JSON:
```json
{"action":"buy_catalog_item","product_id":"<catalog id>","quantity":1,"request_key":"<new UUID>"}
```
The Edge Function verifies the caller's Bearer token with Supabase Auth and derives the buyer UUID from that verified identity. It does not accept price, total, wallet ID, markup, referral recipient, or order status from the client.

The database function locks the product and wallet rows, checks active status, stock, price and available funds, applies the referral user's stored markup capped by `marketplace_settings.reseller_settings.resMax` (default 30%, enabled by default), writes wallet ledger entries, updates stock/sold counts, and creates a processing order in one transaction. It serializes retries by user/request UUID and returns the original order on a repeated request.

## Current limits / not yet connected
- The frontend is not yet wired to this endpoint.
- Catalogue tables are still empty (0 products); do not enable checkout until the source catalogue is imported.
- No auth users or orders existed when verified, so a real purchase could not be end-to-end tested without creating a real account and funding it.
- Signup/referral capture still needs to populate `profiles.referred_by`; reseller markup UI must write to the server profile through an admin-checked endpoint.
- Marketplace settings row `reseller_settings` must be populated from the existing admin settings before production use.
- The order currently stores one product in the existing `orders.items` JSONB shape; data-builder checkout remains separate.
- Existing localStorage accounts, balances, orders, and catalogue edits are not migrated.

The migration SQL and deployed Edge Function source are stored beside this note. No changes were made to `main:index.html` or the live GitHub Pages site.

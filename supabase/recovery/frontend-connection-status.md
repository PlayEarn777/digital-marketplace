# Frontend Supabase connection status

Updated: 2026-12-06

## Connected on the integration branch
- Browser modules load the Supabase auth client and trusted session adapter.
- Categories and products read from Supabase through the publishable key and RLS; localStorage catalogue is not displayed.
- Registration uses Supabase email/password signup, then trusted profile-setup and current-profile endpoints. Optional referral codes are validated server-side.
- Login and logout use Supabase Auth and trusted profile loading.
- Password change and reset requests use Supabase Auth. Reset email delivery still requires SMTP/provider configuration.
- Checkout calls the deployed catalog-purchase Edge Function with a unique UUID idempotency key.
- Server order history and wallet transaction history read through the authenticated account-activity endpoint.
- Effective referral markup is returned by the server current-profile RPC and used for product price display.
- Frontend sends only the publishable API key and the user's Bearer token; no service-role key is present in frontend code.

## Safety gates still active
- Deposit and withdrawal creation UI and proof upload are not yet connected; local wallet controls remain disabled.
- Local admin panel remains disabled; secure admin/owner screens and mutations are not yet connected.
- Referral management/markup editing remains disabled; only price calculation/display and purchase credit are server-side.
- Data-builder checkout remains unavailable for secure accounts until a server workflow is designed.
- LocalStorage accounts, passwords, balances, orders, and device-only catalogue edits are not migrated or trusted.

## Verification and deployment
- Classic inline JavaScript passed a compile check; auth-client and session-adapter module syntax passed normalized compile checks.
- Edge Functions profile-setup, current-profile, catalog-purchase, and account-activity are ACTIVE with JWT verification.
- Catalogue RLS tests passed for anon and authenticated roles (18 categories, 417 products each).
- Current-profile RPC privilege check passed: anon=false, authenticated=false, service_role=true.
- No browser end-to-end test or real purchase test has been performed; no registered test accounts yet.
- No wallet balances changed and no purchase submitted.
- Changes are on secure-supabase-integration only; the live GitHub Pages site has not been deployed from this branch.

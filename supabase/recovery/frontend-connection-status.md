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


## Secure deposit and withdrawal frontend integration (2026-12-06)

- Wallet page now exposes deposit and withdrawal request forms.
- Deposit requests call the authenticated `wallet-operations` Edge Function through `WMAuth.createDeposit`.
- Optional proof files upload directly to the private `marketplace-private` bucket under the authenticated user's UUID folder and an idempotency request UUID. No public URL or data URL is stored.
- Accepted proof MIME types: JPEG, PNG, WEBP, PDF, TXT; maximum 10 MB, matching the bucket's configured limit and allowed MIME types.
- Withdrawal requests call `wallet-operations` through `WMAuth.createWithdrawal`; the browser no longer deducts or writes local wallet balances.
- Both actions refresh the trusted profile and account activity after success. Request UUIDs and uploaded proof paths are retained during in-page retries.
- Payment receiving details are not yet configured from a trusted server source. The deposit form directs users to use official administrator-provided payment details; local browser settings are not trusted.
- No real deposit, withdrawal, upload, or balance change was performed. No live-site deployment or merge.


## Secure wallet administration and payment methods (2026-12-06)

- Wallet-operations Edge Function version 4 provides authenticated actions for pending wallet queues, payment method reads/updates, signed deposit-proof URLs, and wallet review actions.
- Server-only database RPCs verify `private.user_roles` owner/admin before exposing queues, updating payment settings, or issuing a proof path.
- Payment methods are stored in `public.marketplace_settings` under `payment_methods`; only active methods are returned to signed-in users.
- Deposit creation validates the selected method against active server-configured methods.
- Customer deposit form displays server-configured receiving details and instructions.
- Secure admin panel supports deposit approve/reject, withdrawal approve/reject/mark-paid, private proof viewing through short-lived signed URLs, and payment-method management.
- No localStorage role or balance is used for administrative authorization.
- No real deposit, withdrawal, approval, or payout was performed. Payment methods remain unconfigured until a trusted administrator saves them.
- Integration branch only; live website remains unchanged.

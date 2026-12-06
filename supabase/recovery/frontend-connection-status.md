# Frontend Supabase connection status

Updated: 2026-12-06

## Connected on the integration branch

- `index.html` loads `supabase/frontend/auth-client.js` and `session-adapter.js` as browser modules.
- Catalogue categories and products are read from Supabase through the publishable-key client and RLS; localStorage catalogue is not used as the displayed source.
- Registration uses Supabase email/password signup, then the trusted `profile-setup` and `current-profile` endpoints. The referral code is submitted as an optional signup field and validated server-side.
- Login uses Supabase email/password sign-in and loads the trusted server profile.
- Logout uses Supabase Auth.
- Password changes use Supabase Auth `updateUser`; forgot-password requests use `resetPasswordForEmail`.
- Catalogue checkout calls the deployed `catalog-purchase` Edge Function with a unique UUID request key. The server verifies the session and performs the atomic purchase.
- Order history and wallet transaction history read from the authenticated `account-activity` endpoint.
- The shared Edge Function request helper sends the publishable `apikey` and the user's Bearer token. No service-role key is present in frontend files.

## Safety gates still active

- The legacy browser-only wallet deposit/withdrawal UI is disabled; secure create-deposit/create-withdrawal calls and proof upload are not yet connected.
- The legacy local order list is disabled; only server order history is displayed.
- Local referral markup/commission UI is disabled; purchase calculations are server-side, but secure reseller settings/profile management UI remains to be connected.
- The legacy local admin panel is disabled. Admin/owner workflows must be connected to trusted server roles and server-side admin endpoints before re-enabling.
- The data-builder checkout remains separate and unavailable for secure accounts until a backend is designed.
- Old localStorage users, passwords, wallets, orders, and device-only product edits are not migrated or trusted.

## Verification and deployment

- The classic inline JavaScript in the updated `index.html` passed a JavaScript compile check.
- The deployed Edge Functions `profile-setup`, `current-profile`, `catalog-purchase`, and `account-activity` are ACTIVE with JWT verification enabled.
- Catalogue RLS was separately verified: anon and authenticated roles each read 18 categories and 417 products.
- No live browser end-to-end test has been run; no registered test user exists yet.
- No purchase was submitted and no wallet balance was changed.
- Changes are on `secure-supabase-integration` only. GitHub `main` and the live GitHub Pages site are unchanged.
- Password-reset email delivery still requires working SMTP/email provider configuration; no SMTP is currently configured.

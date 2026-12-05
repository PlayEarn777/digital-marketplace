# Frontend authentication client — implementation status

## Added
- `supabase/frontend/auth-client.js` provides a browser-side Supabase Auth client using the project's publishable key (never the service-role key).
- Email/password sign-up and sign-in.
- Calls the deployed `profile-setup` Edge Function after sign-up using the returned access token.
- Captures a referral code supplied by the caller and sends it to the server-side profile setup function.
- Session retrieval, sign-out, password-reset email request, and authenticated password update.
- No client-side role assignment or admin privilege logic.

## Not integrated yet
This file is deliberately not loaded by the live HTML. The existing app still derives `ME`, roles, wallet balances, orders, and admin visibility from localStorage. Loading this client alone would not secure those screens and could create a misleading mixed-auth state.

## Required before integration
1. Build a server-backed current-profile endpoint that returns only the authenticated user's profile, role, and wallet summary; never trust client metadata for roles.
2. Replace the old localStorage session/auth functions and remove client-side password storage, OTP generation, password changes, and local account creation.
3. Gate all admin routes and privileged UI using server-returned role data, while keeping all actual authorization in RLS/Edge Functions.
4. Migrate wallet, deposits, withdrawals, purchases, orders, support, and referral workflows to their server-side endpoints before enabling those screens.
5. Preserve catalogue seed data and stable product/category IDs; do not run the import/overwrite workflow.
6. Test signup, profile setup, login, refresh persistence, logout, password recovery, and unauthorized role access with a real test account.
7. Only after user approval, merge and deploy the integration branch.

## Current status
- Module source committed on `secure-supabase-integration`.
- Not loaded by `index.html`; live site and `main` remain unchanged.
- No account credentials or secrets are included.
- The Supabase publishable key is intended for browser use; RLS and server-side authorization remain mandatory.

# NestSwarm account preview

This branch adds optional Create Account, Sign In, Sign Out and read-only online profile. Guest play and its local rewards remain available. No password/token is placed in a file, log, settings, or wallet, and no refresh token is retained; the in-memory session expires and needs sign-in again. The account client verifies the server's verified-email user and the self-owned profile response. Supabase hosted project URL + publishable key can be public; never ship a secret/service-role key. Project settings intentionally disable requests (`nestswarm/account_requests_enabled=false`) until the project owner validates email confirmation, delivery, and launch configuration. The only allowed service host type is HTTPS on a Supabase project domain, no redirects.

## Verification email
Use Supabase default verify-email link and manually return to the game to sign in after verifying. This avoids relying on custom OTP templates (new Free projects with default SMTP cannot customize those). Verify Confirm Email is enabled. Set an allowed, HTTPS first-party confirmation landing page and safe URL redirect settings; do not accept arbitrary redirects or extract tokens from an untrusted URL. For real public launch, configure and test production SMTP, account recovery, abuse rate limits, and deletion flows. No actual email is sent by this test.

## Backend
`supabase/migrations/20261228155302_nestswarm_player_accounts_and_private_economy.sql` is an applied tracked migration for the dedicated NestSwarm project. Explicit API grants and RLS restrict reads to a verified user’s own row; no client INSERT/UPDATE/DELETE, guest balance import or fake settlement. Private ledger and verified purchase records are writable only by a trusted backend role; no checkout or purchase product catalog is live. No private schema exposure in Data API settings. Future authoritative multiplayer service must validate match outcomes / verified receipt, atomically insert an idempotent event and update balances. Offline results must never be accepted as authoritative economy. Display name is a decorative non-unique label, UUID is identity.

Reference:
- https://supabase.com/docs/guides/auth/passwords
- https://supabase.com/docs/guides/auth/managing-user-data
- https://supabase.com/docs/guides/getting-started/api-keys
- https://supabase.com/changelog/45329-breaking-change-tables-not-exposed-to-data-and-graphql-api-automatically
- https://supabase.com/docs/guides/auth/auth-email-templates
- https://github.com/supabase/auth/blob/master/openapi.yaml

## Verification completed
Local Godot mock tests exercise the real Account Menu and protocol contract with synthetic tokens, no network calls. Run `godot --headless --path . --script res://tests/account_service_smoke.gd` in an isolated user-data directory. `SupabaseReview/policy_smoke.sql` was executed against the dedicated project, with rollback leaving all synthetic users and economy events absent. Security advisors returned INFO only for deliberately deny-all private RLS tables; performance advisor noted unused purchase FK index in empty database. No real auth signup, delivery, password reset, deletion, or paid purchase tested. Before enabling real requests, validate Confirm Email provider, safe redirect page, production SMTP, recovery and deletion authorization.

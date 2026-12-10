# Worldroot v0.4.1 — Creator invitations

**Prepared, not deployed.** Current verified version is v0.4. This is an incremental patch built from matching v0.4 and v0.3.2 repository files. Do not overwrite portal-config.js, creator.js, creator.html, or your existing database data.

## 1. Supabase database
Back up the database and save the current admin snapshot function definition (or retain the v0.4 archive). Run `setup/05-creator-invitations.sql` in the SQL Editor. It replaces the existing snapshot with a backward-compatible version and adds two founder-checked functions. It does not create or invite any users. Expect Success / No rows returned. Do not rerun 01, 03 or 04.

## 2. Supabase Edge Function
In the existing project, go to Edge Functions and deploy a new function via the dashboard editor, named exactly `worldroot-invite`. Copy all of `supabase/functions/worldroot-invite/index.ts` into its index.ts. Deploy. The example CLI configuration is included if you prefer CLI, but do not deploy that minimal config over an existing full Supabase configuration.

The function independently validates the caller JWT through Supabase Auth, checks the founder through a database RPC, and only then uses a server-held secret. The CLI config disables the legacy gateway JWT check; if the dashboard gateway rejects valid user JWTs with Invalid JWT, disable ONLY the legacy JWT check for this function using its settings. Do not remove the in-function JWT validation or founder checks. An anonymous request must still fail. Built-in hosted environment variables supply the API keys; do not copy secrets into the browser or GitHub. Do not add a service key to portal-config.js.

**Leave WORLDROOT_INVITATIONS_ENABLED absent or false for now.** That is the default fail-closed state. It prevents actual invitation sends until the email domain and access checks are ready. The function accepts browser requests from the production origin only, https://worldroot-rgnk.vercel.app. If you change your production domain, update this origin and the allowed Auth redirects before using it.

## 3. GitHub and Vercel
Replace only these files under worldroot-site:
- admin.html
- assets/js/admin.js
- password.html
- assets/js/password.js

Keep `CHANGELOG.md` at the repository root. Store setup SQL and server function source outside worldroot-site. Keep all secret values out of GitHub. Vercel will redeploy after your commit. Hard refresh and sign in from the production domain in the same tab. Existing project cards and admin actions should still work.

## 4. Domain and email (before enabling invitations)
Verify an owned sending domain in Resend, configure the Supabase SMTP sender to an address on that domain, and verify delivery to a controlled test recipient other than the Resend account address. Retain disabled public signups. Confirm `https://worldroot-rgnk.vercel.app/password.html` remains allowlisted, and that the Invite user template uses `{{ .ConfirmationURL }}`. Disable link/open tracking for authentication messages; rewriting single-use links can cause trouble. The existing recovery template remains unchanged.

## 5. Authorization and workflow tests
With sending disabled, use the new form as founder with a valid unused test email (one you control). Expect the disabled message, not an email or account. An existing email should report account already exists. Check that the ordinary admin/project functions still work. Test an anonymous request and a signed-in non-founder account against the endpoint and database functions; both must be rejected, with no auth users created. You can use a controlled non-founder account created manually in Supabase for this purpose. Test project and avatar isolation too. Do not use real collaborators until the checks pass.

Then set `WORLDROOT_INVITATIONS_ENABLED=true` in Supabase Edge Function secrets/settings and deploy/restart if required. Invite a controlled test address, select name/division/one non-admin role, and check Resend logs. Click the invite link and set a password on password.html. Sign in on the production Creator Portal. Verify the assigned role, private profile and lack of founder access. Confirm directory status changes to signed in and audit contains invite_creator. Try a duplicate invitation; it must be rejected. Test that founder protection and project assignment still work. Keep sending disabled if these tests fail.

The email send and profile provisioning are separate operations. If sending succeeds but the database provisioning fails, the panel reports partial completion; refresh the directory and provision/activate the existing Auth user manually, adding their role. If an email send times out, check Auth users and Resend before retrying. Never automatically delete a user. For an expired invite, use the existing password recovery flow for that registered address after checking its account status; resend automation is deferred. The status label describes Auth activity, not verified delivery or password creation. Initial role is limited to non-administrative roles; assign any additional roles via existing tools.

## Rollback
Set WORLDROOT_INVITATIONS_ENABLED=false first. Restore admin.html and admin.js from v0.4, password.html and password.js from v0.3.2. The new SQL functions can remain unused; the extra snapshot fields are backward compatible. If needed, restore the v0.4 snapshot definition only (do not rerun the whole v0.4 migration). Existing invited accounts and audit rows are preserved. No rollback should delete accounts or project records.

## References
- Supabase dashboard Edge Functions: https://supabase.com/docs/guides/functions/quickstart-dashboard
- User invitations: https://supabase.com/docs/reference/javascript/auth-admin-inviteuserbyemail
- Auth headers: https://supabase.com/docs/guides/functions/auth-headers
- Hosted secrets: https://supabase.com/docs/guides/functions/secrets
- Email templates: https://supabase.com/docs/guides/auth/auth-email-templates

Validation: JavaScript/TypeScript syntax and archive integrity only, plus mocked Edge Function authorization/flow tests if recorded in TEST-NOTES.md. No live database, SMTP, Edge Function or browser verification was performed during this build. The domain and full security checks are launch blockers.

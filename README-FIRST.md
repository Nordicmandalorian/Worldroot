# Worldroot v0.4.3 — Skadiworx backend integration

Incremental update based on the current GitHub blob hashes. Requires v0.4.1 database and Edge Function plus v0.4.2 public branding. No need to wait for Resend domain verification to install this update.

## 1. Supabase SQL (first)
- Back up the database. Ensure `WORLDROOT_INVITATIONS_ENABLED` is `false` during the upgrade.
- Run **setup/06-skadiworx-integration.sql** in SQL Editor. Expect Success / No rows returned. If an error occurs, stop and share it; the migration is transactional. Do not rerun 01–05 or drop existing tables.
- Run **setup/verify-06-skadiworx.sql** separately. All four columns should be `true`.
- Optional: run **setup/optional-founder-skadiworx-role.sql** if you want your own profile to show Skadiworx · Developer. Founder access already covers all projects. This optional operation is idempotent. No projects will be moved automatically.

## 2. Existing Supabase Edge Function
- Open Edge Functions > worldroot-invite > Code (edit existing function). Replace the complete `index.ts` with `supabase/functions/worldroot-invite/index.ts` from this package; deploy updates under the same name. Do not create a second function.
- Keep legacy JWT verification OFF for this function as previously configured. The existing token verification and founder database check remain in the code. Do not remove the invitation safety switch or expose secret credentials.
- Keep the invitation origin and redirects on `https://worldroot-rgnk.vercel.app`. Leave the password redirect allowlist unchanged. The other Vercel hostname is not enabled for invitations. Existing Resend settings need no changes for this release.

## 3. GitHub
Merge the four files under `worldroot-site/` into the existing folder and replace root `CHANGELOG.md`. The GitHub-only ZIP contains exactly these replacements. Leave `portal-config.js`, `password.html`, `password.js`, `profile.js`, existing CSS and public pages unchanged. SQL and Edge Function code are for Supabase, not the deployed static directory.
Commit: `v0.4.3 - Skadiworx backend integration`. Verify Vercel deploys and refresh the Creator Portal.

## 4. Smoke tests
- Sign in as founder using the canonical production URL. Check that Administration opens and a Skadiworx overview appears.
- Check Skadiworx in project, role and invite division lists. The available role names remain unchanged; use Developer or Contributor for technology work.
- Edit the existing Worldroot Creator Portal project and select Skadiworx only if you actually want to reclassify it, or create a real Skadiworx project. Verify its saved division in the creator dashboard after reload. If using the optional role migration, check your role label too.
- With sending still disabled and a fresh controlled test email, try an invitation with Skadiworx + Developer. Expect the disabled message, not a sent email. Verify there is no new account.
- Once Resend's overall domain is verified, configure the SMTP sender, test recovery, verify non-founder rejection and then perform a controlled invitation test before inviting collaborators. Do not publish confidential work before permission tests pass.

## Scope and rollback
No profile, role, project or email data is removed; no new privileges are granted by default. Existing role types and project-access rules are reused. No new production credentials are included. The founder is still protected and only the founder can use admin RPCs. A UI rollback uses the previous v0.4/v0.4.1 files; the expanded database constraints can safely stay in place. Do not revert constraints if Skadiworx rows exist. Keep external invites disabled if the update fails.

Validation: matched source Git blobs, checked JS syntax and TypeScript syntax, compared allowlists and verified archive contents. No live database execution, function deployment or browser session tests were performed by the assistant.

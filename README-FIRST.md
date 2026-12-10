# Worldroot Creator Portal • v0.2 foundation

This is a **patch**, not a replacement for the public website. The original site remains in your GitHub repository. Preserve Vercel's working Root Directory setting: `worldroot-site`. The patch introduces an invitation-only sign-in and a private, read-only project dashboard with server-enforced access rules. It is not activated until you connect a real Supabase project.

## 1. Upload the website patch
Extract the ZIP. Merge the contents of its `worldroot-site` folder into the existing `worldroot-site` folder in `Nordicmandalorian/Worldroot`. The only replaced public page is `creator.html`; three new files are added under `assets/js` and `assets/css`. Do not create a second nested `worldroot-site` directory. Keep `setup/` and this README outside the deployed web root (or keep them offline). Commit to `main`; Vercel will redeploy automatically if Git integration is configured. The page initially shows a setup notice with sign-in disabled.

## 2. Create and configure the backend
1. Create a dedicated Worldroot project at https://supabase.com/dashboard. Use a strong admin password and enable MFA on your Supabase account.
2. In the SQL Editor, run `setup/01-portal-schema.sql` once on that new project. The migration creates the four tables, explicitly grants read-only access to authenticated users, and enables Row Level Security (RLS) on every table. Anonymous users and browser writes are denied. Assignments and roles cannot be self-edited.
3. In Authentication settings, keep the Email provider enabled, disable public sign-ups, and set the Site URL to your exact production Creator Portal page, such as `https://YOUR-ACTUAL-VERCEL-DOMAIN/creator.html`. Add that same exact URL to the allowed redirect list. Keep the default magic-link email template. Reconfigure when the final domain changes; avoid broad wildcard redirects.
4. Configure a custom SMTP sender for real creator invitations and login emails. Supabase's built-in email delivery is restricted to authorized team emails and has low test limits; do not invite outside authors until production SMTP is configured.
5. In Authentication > Users, create or invite your own account. The default invitation flow uses the configured Site URL. Copy your actual Auth user UUID, then use the founder statements in `setup/02-admin-examples.sql` to create an active profile and assign roles. Every new creator requires an active profile and an invitation. Admin access is global and can see every project; do not grant it to ordinary contributors.
6. In the Supabase Connect/API Keys panel, copy the project URL and **publishable key** (prefix `sb_publishable_`). Fill the two blank fields in `worldroot-site/assets/js/portal-config.js`. Never copy a secret key, legacy service_role key, SMTP password or database password into GitHub or the browser. The publishable key is intended to be public; RLS is the real data protection. This release accepts hosted Supabase `.supabase.co` URLs and modern publishable keys only.
7. Commit the config change and open the live `/creator.html`. Request a sign-in link. Your profile should appear after clicking it. The browser session is stored in sessionStorage rather than localStorage and is not a substitute for MFA.

## 3. Required checks before inviting creators
- Signed out: no project data returned through the Data API; no private dashboard visible.
- Create two non-admin test users and two sample projects; assign each to only one user. Each can view their own profile/roles and assigned project only. Test the API directly as well as the UI. Check attempted cross-account SELECT, INSERT, UPDATE, DELETE and role escalation are denied or return no rows. An empty query result is expected for unauthorized project reads.
- Founder administrator: can view all project records but can only see their own role/profile rows from the portal. Role assignment and project creation are managed in Supabase Dashboard until a secured admin console is built.
- Set a test profile `active=false`, refresh and try a direct API query. Projects/roles/memberships must be unavailable even if the user has a session.
- Sign out, refresh, and verify the dashboard is cleared; verify an uninvited email does not create an account.
- Verify magic-link delivery, expired/invalid links, mobile display, and the production redirect URL. The app loads the pinned Supabase browser SDK from jsDelivr only when configured. Vendor or bundle the SDK with integrity verification and review security settings before handling sensitive data.

No live Supabase instance was connected during development. Do not store actual manuscripts, legal documents, royalty information, personal addresses or private media until authenticated integration, RLS, backups, logging, account recovery, MFA, and storage permissions are independently tested. GitHub is for website code, never unpublished creator submissions or secrets.

## Next releases
1. Founder/admin console (secure server-side invitations, membership changes and project management with auditing).
2. Publishing desk: manuscript versions, editorial stages, comments, private storage, approvals and release calendars.
3. Cross-division project tools: tasks, scoped collaboration, media asset workflow.
4. Contracts/rights/royalty tools only after stronger privacy and security review.

Official docs:
- https://supabase.com/docs/guides/auth/auth-email-passwordless
- https://supabase.com/docs/guides/auth/auth-smtp
- https://supabase.com/docs/guides/auth/redirect-urls
- https://supabase.com/docs/guides/database/postgres/row-level-security

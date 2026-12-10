# Worldroot v0.4 — Founder Administration (initial release)

This patch adds a separate, founder-only administration page to the existing v0.3.2 Creator Portal. No configuration key, password, profile photo, or password-recovery code is replaced. It assumes the v0.2 and v0.3 migrations are already installed.

## Before installing
- Back up your database and preserve your working v0.3.2 repository revision. Test on a separate Supabase project with suitable test accounts if possible.
- Review `setup/04-founder-admin.sql`. The singleton founder is preconfigured with the existing founder account UID supplied during setup. It must match an active global administrator in this project. Do not run the migration if the UID does not match.
- SQL is a one-time transactional migration; do not run it a second time after success. If an error occurs, retain the error message and resolve it before publishing the new files.

## Install
1. In Supabase SQL Editor, run the entire `setup/04-founder-admin.sql` file. Keep SQL outside your public website folder.
2. Merge only the supplied `worldroot-site/` files into their matching GitHub paths. Replace `creator.html` and `assets/js/creator.js`; add `admin.html`, `assets/js/admin.js`, and `assets/css/admin.css`. Preserve `portal-config.js`, `password.html`, `password.js`, profile assets, all other site files, and your Vercel root directory.
3. Commit and redeploy. Sign in normally, then click Administration in the Creator Portal (same browser tab). The link is shown to global administrators; the database allows only the protected founder to use the panel.

## What this release does
- Command Center: counts and summaries for each division.
- Creator Directory: list existing Auth users, provision an inactive creator profile, activate/deactivate workspace access, grant/revoke existing creative roles (except founder changes).
- Projects: create/edit projects and milestones, assign/remove active creators.
- Activity: latest 100 actions made via the admin RPC. Dashboard edits are not logged here. This is an operational activity record, not a comprehensive immutable audit system.
- All admin reads and mutations are server-authorized by database functions. No service_role or SMTP secret is included. Authenticated non-founders and anonymous users must not be able to retrieve the snapshot or mutate data. Founder identity and privileges cannot be modified by this panel. Trusted database operators can still modify them outside the portal.

## Onboarding boundary
New Auth accounts must still be created/invited in Supabase Authentication > Users. Do not share passwords. The admin panel can provision profiles for those existing accounts. Provision, assign appropriate roles, activate, then have the user sign in. Do not invite external creators until your sending domain and delivery are verified. Direct invitations, division leadership designations, delegated administrators and full profile review are future additions; this release only manages current role vocabulary. Deactivation blocks access governed by existing RLS, not authentication itself.

## Acceptance tests before real onboarding
- Founder signs in with password and can still edit their profile and reset a password.
- Open Administration and confirm correct existing creator/role counts. Create a test project, edit it and verify the milestone appears in the Creator Portal. Assign founder to it and verify the activity entry. No delete-project function is included; use a test environment for disposable projects.
- Use a separate test Auth account (not the founder): provision inactive, assign a role, activate, assign one project. Test that it sees only its permitted projects and own profile/photo, not another user's data. Verify anonymous and non-founder RPC requests are rejected, including direct calls that bypass the UI. Test an ordinary global administrator too: it must not enter founder administration (its existing dashboard project-read permissions are unchanged).
- Verify founder cannot be deactivated or have roles revoked through RPC; verify no direct browser writes to privileged columns/tables. Verify deactivation blocks restricted data reads and storage access. Previously displayed or downloaded data cannot be recalled.
- Check that password recovery and Resend still work, and inspect mobile layout.

## Validation and limitations
JavaScript syntax checked with Node. Package built from v0.3.2 replacement files; founder migration based on the supplied v0.2/v0.3 schemas. The database migration and security behavior have not been executed against your live project or a local PostgreSQL instance, and browser/mobile testing is outstanding. Treat as an initial build, not production security certification. No GitHub or Supabase changes have been made by the assistant.

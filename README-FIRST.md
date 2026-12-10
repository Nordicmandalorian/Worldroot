# Worldroot Creator Profiles — v0.3
One Tree. Infinite Roots.

This patch extends the v0.2 Creator Portal with a **My Profile** workspace. It does not replace the public site, modify the Mythgraven correction, or overwrite your Supabase configuration. The existing overview, login and project roles remain available. Profile details and photos are private; a public author directory and publishing approval workflow are future features.

## Install
1. If you have not already installed v0.2, do that first using its README and `01-portal-schema.sql`. Configure the Supabase project, invitation-only authentication, redirect URL, active founder profile and publishable browser configuration as described there.
2. In that same Supabase project's SQL Editor, run `setup/03-creator-profiles.sql`. This extends the existing `wr_creators` table and creates a private profile-photo bucket; it does not recreate the tables or wipe creators. The script is intended to be rerunnable. It requires the v0.2 schema and Supabase Storage. Review any pre-existing broader storage policies before deploying, because permissive policies combine with OR.
3. Extract the `worldroot-site` folder from this ZIP. Merge its contents into the existing `worldroot-site` folder in `Nordicmandalorian/Worldroot` (do not nest an additional folder). Replace `creator.html` and `assets/js/creator.js`; add `assets/js/profile.js` and `assets/css/profile.css`.
4. Keep `setup/` and this README outside the deployed web root. Preserve `assets/js/portal-config.js` with your existing public project URL and publishable key. Do not upload secrets, credentials, or private creator data to GitHub.
5. Commit to `main`. Keep Vercel's Root Directory set to `worldroot-site`, Framework Preset Other, no build/install command and Output Directory `.`. Open the deployed `creator.html`, sign in and click **My Profile**.

## What's new
- Display name, pen name/professional alias, optional pronouns, headline, creative focus, biography, website and portfolio/social profile. Live profile preview, character count, Save and Discard.
- Optional private photo (JPEG/PNG/WebP, 5 MB max), upload/replace/remove, initials fallback. Upload and text save are separate actions.
- Read-only sign-in email and assigned creative roles. No ability to self-assign roles, change account activation, or change memberships. One profile per Auth user.
- Responsive layout and keyboard-accessible controls. User text is rendered as text, not HTML; links require HTTPS and cannot contain embedded credentials in the UI.

## Verify before inviting creators
The frontend was exercised in Chromium with inlined page assets and a mock Supabase client. This verified profile load, edit, save/discard, text escaping, HTTPS validation, photo upload/removal, mobile width and clearing private state. Ordinary browser navigation to the local test server was blocked by the environment; real authentication, deployed redirects, SQL migration and storage policies have not been run against your actual project. Screenshots use fictional demo data, not a real account.

Using two separate test users A and B, with their own active profiles:
- A edits only allowed fields on A's row; B sees no change to B's own row. Verify profile fields and photo persist after a new sign-in.
- From a browser client using A's authenticated session, directly attempt to update B's row, set A's `active` or `user_id`, insert/delete profile rows, change roles, and modify project assignments. All unauthorized actions must fail or affect zero rows. Verify using the dashboard.
- Check anonymous users cannot read creator records or download an avatar. A cannot read, list, upload, overwrite or delete B's avatar. Confirm the bucket remains private, the single permitted object key is `<auth-user-uuid>/avatar`, and any other storage policies cannot grant broader access. Check invalid MIME and oversized files are rejected. Inspect the storage bucket and confirm removal actually deletes the object.
- Set A inactive, refresh the portal, and check the Data API and Storage API reject profile updates and avatar access. The existing v0.2 policy still allows an inactive signed-in user to read their own profile row; project access and editing are blocked. Sign out and ensure private UI and form values clear.
- If profile editing is disabled after successful sign-in, confirm the migration succeeded and refresh. If photo actions fail, inspect the Storage bucket and policies.

Do not handle sensitive documents or royalties until live security checks, MFA and operational backups are in place. Public profile publishing, admin invitations/approvals, and multiple social links are deliberately deferred. The login email is not part of any future public profile preview.

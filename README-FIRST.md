# Worldroot Creator Portal v0.3.2 — Password setup, change and recovery

This patch includes the v0.3.1 email/password login and adds a dedicated recovery page. It is based on the v0.3.1 files verified against the main branch of Nordicmandalorian/Worldroot. It does not change the existing database, roles, photos, profile code, site pages outside the portal or portal-config.js. Keep public registration disabled.

## 1. Supabase: allow the new password recovery URL

In Authentication > URL Configuration, retain the current Site URL and the existing redirect URL:

    https://worldroot-rgnk.vercel.app/creator.html

Add this exact additional redirect URL, then save:

    https://worldroot-rgnk.vercel.app/password.html

Do not replace the existing creator.html URL. Do not use wildcard redirect URLs. No SQL migration is required. Keep Email authentication enabled. In the password recovery email template (Authentication > Email Templates), the reset link must use `{{ .ConfirmationURL }}`. The default template already uses this. If the template was customized to use a different link or PKCE/token-hash callback, restore the default recovery template or adapt it deliberately. This site uses the existing implicit flow.

Recommended: set the server-side minimum password length to 12 in the Email provider password security settings. Consider enabling the current-password requirement for ordinary password changes (recovery does not require the old password). Review email rate limits and configure custom SMTP before admitting creators outside the Supabase project team. Default Supabase email delivery may be restricted, slow or rate-limited. This release does not eliminate the need for an email for password recovery; normal login uses email and password without sending a link.

## 2. GitHub: replace or add these four files under the existing worldroot-site folder

- creator.html (replace)
- assets/js/creator.js (replace)
- password.html (new)
- assets/js/password.js (new)

Upload to the existing main branch, not a nested duplicate worldroot-site folder. Keep the existing portal-config.js and all profile assets. Commit, then confirm the Vercel production deployment is Ready. No Vercel setting changes.

## 3. Use password setup or recovery

1. Open https://worldroot-rgnk.vercel.app/creator.html and click Forgot password? Set or reset password. The same page is linked under My Profile > Account & access.
2. Enter your existing account email and request the link. The same neutral response is shown for all addresses, including unknown accounts and delivery errors; it does not guarantee delivery or reveal membership.
3. Open the most recent Supabase reset email. The verified callback opens password.html and displays the account email and two new-password fields. Use a unique password of at least 12 characters and no more than 72 UTF-8 bytes. Do not forward this link or share your password. If the link is invalid, expired or the page is reloaded, request a new link. The recovery session is deliberately not persisted.
4. Save the new password. The page requests global sign-out to revoke existing refresh tokens (already-issued access tokens may remain valid until expiry), clears this tab's regular portal session and offers a link back to the creator login. A sign-out failure is reported separately from successful password saving.
5. Return to the Creator Portal and sign in with the new password. Verify that the profile, photo, and roles are intact. On another device, test the new password and confirm the old password is rejected. Other tabs may require manual sign-out if their previous session still exists.

First-time setup works for an existing eligible Auth user with access to the registered email. The administrator must still create/confirm or invite the account and provision an active creator record and roles. Reset does not create accounts or grant workspace access. Changing a password from My Profile uses the same email recovery process rather than a direct change form. Keep the existing magic-link fallback for regular sign-in.

## 4. Tests and limitations

JavaScript syntax checks and mocked DOM/Auth tests passed for recovery requests, neutral responses, valid/invalid callbacks, mismatched passwords, weak passwords, lost sessions, successful reset, global sign-out request and sign-out failure. These tests do not prove live Supabase email delivery or callback behavior. Test the whole flow on desktop and mobile before onboarding any external creators. No GitHub or Supabase changes were applied by the patch author. No MFA or custom email delivery is included.

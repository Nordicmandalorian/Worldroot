# Worldroot Creator Portal v0.3.1 — Password login

Replace only these two files in the existing GitHub repository (main branch):
- worldroot-site/creator.html
- worldroot-site/assets/js/creator.js

Keep portal-config.js, all profile files, existing Supabase data and Vercel settings unchanged. No SQL migration. Do not enable public sign-ups. Existing users can sign in with their existing password, provided Email authentication is enabled and the user has a password. Email link remains available as an optional fallback. Password manager autocomplete is enabled. Sessions remain tab-scoped, as before. No password is stored by this site's code. Self-service password reset/change and first-time password setup are not included; contact the administrator for password assistance. Do not create a second account to change a password.

After deployment, test on desktop and mobile in a new browser tab: correct password, incorrect password, sign-out, re-login, profile persistence and optional email-link fallback. Also verify an unactivated account cannot access workspace data. Before inviting other creators, test account permissions and configure password recovery and email delivery. The patch does not add MFA.

The patch is based on the v0.3 files whose Git blob hashes matched the live GitHub repository when inspected. No repository write or live authentication test was performed.

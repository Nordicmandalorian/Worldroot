# Worldroot — v0.4.4 release notes

## v0.4.4 — Creator Independence (prepared, not deployed)

- Delegated global Worldroot Administrator access with immutable founder protections and self-account safeguards.
- Owner-managed My Projects and My Worlds studios; project progress, archive, management transfer, official designation requests, public world review and dynamic Our Worlds.
- Migration 08 retains existing projects, seeds Mythgraven and Aeridane, and requires Privacy Policy / Terms v1.1 acknowledgement. Existing v1.0 documents retained.
- Permanent account deletion and cancellation remain disabled; no activation until a separate secured deletion release. No domain or email infrastructure changes.
- In-memory mocked browser flow and static checks passed; live SQL and permission testing pending. Follow README-v0.4.4.md.

# Worldroot Development Changelog

One Tree. Infinite Roots.

**Baseline recorded:** December 10, 2026. **Live reported baseline:** v0.4.3 Skadiworx integration, external invitation delivery and multi-user permission checks (user-reported). **Current package:** v0.4.3.4 creator privacy, directory and account management; prepared for controlled installation and testing. User reports canonical-domain redirect, founder login, account recovery and new invitation delivery working. New invitee acceptance remains pending.

This log distinguishes built features from user-verified production behavior. Keep this file at the repository root, outside the static `worldroot-site` deployment directory. Append release notes; retain past entries. Dates refer to the known development milestones, not independently verified commit timestamps.

## [0.4.3.4] — Privacy, creator identity and account management (prepared, 2026-12-11)
- Add Privacy Policy v1.0, Terms of Use v1.0, account deletion instructions and a mandatory server-recorded acknowledgement dialog; existing creators and founder must accept. Proposed adult-only beta and private-by-default directory require owner review before adoption.
- Add authenticated Creator Directory with opt-in pen name, photograph and biography, preview, and private-by-default controls. No public listing or personal-name fallback.
- Add read-only founder profile viewer, account and acceptance status, password reset requests, unused-invitation cancellation and permanent deletion with explicit email confirmation, founder reauthentication and audit records. Keep personal profile editing owner-only.
- Migration `setup/07-creator-privacy-and-accounts.sql` gates private access; new `worldroot-account-management` Edge Function proxies authorized avatars and account operations. Permanent deletion defaults disabled until disposable-account tests pass. Shared projects retained, failed cleanup reported as incomplete.
- Standardize copyright to Worldroot Enterprises © 2026. (website footer year rolls over automatically). Preserve Artisan’s Corner and Bazaar branding, domain, invitation function and existing project data. No SMTP changes or checkout.
- Local JS syntax, TypeScript transpilation and mocked Chromium interaction checks passed. Live migration, policy compliance review, RLS, email/photograph access, actual account deletion and end-to-end verification remain pending. See README-v0.4.3.4.md.

## [0.4.3.3] — Official emblems and founder workbench (prepared, 2026-12-11)
- Includes the v0.4.3.2 public and onboarding changes, so it can be applied whether or not that patch was installed.
- Use the two supplied WebP emblems unchanged: The Artisan's Corner division card and page, and clickable Bazaar homepage feature and shop preview.
- Founder Administration now has single-panel Command Center, Creators, Projects and Activity tabs; clickable dashboard metrics and division cards; searchable creator and project lists; direct selection of existing records; project division filter; a new-project button; and on-demand invitation form.
- Existing founder RPCs continue to support account activation/deactivation, role assignment/revocation, project detail edits, and membership assignment/removal. Add project assignment/removal from the selected creator view. No schema or permissions changes. Existing creator personal profile/email editing remains outside the founder interface.
- No checkout, orders, payment collection, or branded authentication email changes. Preserve canonical origin and the working invitation service.
- Production deployment and real-account retest remain pending, including the newest invitee's acceptance.

## [0.4.3.2] — Artisan's Corner, Bazaar preview and usability (prepared, 2026-12-11)
- Rename Worldroot Art to The Artisan's Corner in the public website, creator role/project labels and founder administration. Keep `art` as the database division key and `art.html` as the existing route.
- Add The Bazaar to shared public navigation and footers, plus a homepage feature and `bazaar.html` coming-soon page. This is a shared shop preview, not a seventh division. No payments, inventory, orders or checkout yet.
- Clarify first-time setup, expired links, project assignments and profile onboarding; show a clearer founder-only denial message. Extend the mobile menu breakpoint and bump cache versions for changed scripts and styles.
- Use existing Worldroot branding and the art icon temporarily. Custom Artisan's Corner and Bazaar logos are not included, pending approved assets.
- Preserve existing canonical origin, invitation function, session logic, Supabase schema, roles and permissions. No new backend operations or settings.
- Pending after deployment: public navigation on desktop/mobile, creator/profile access, admin invitation and assignment behavior, and second author's acceptance. Prior invitation delivery reported working after canonical redirect correction.
- Prioritize v0.4.4 usability: project search/filters, active versus completed projects, clearer milestones, mobile layout and founder workflow improvements. Progress and task tracking require a separately tested data model. Defer live store payments and fulfillment until designed and secured.

## [0.4.3.1] — Official domain migration (prepared, 2026-12-11)
- Set the canonical invitation origin and password setup destination to `https://theworldroot.com`; synchronize the repository Edge Function source with the user-reported live update.
- Update the founder Administration invitation-origin guard and bump its script cache version. Creator and password scripts already derive redirects from the current origin.
- User reports domain purchase and connection to Vercel, Supabase Site URL and redirect allowlist updates, and deployment of the lowercase `worldroot-invite` function with the new origin.
- No schema, role, account, secret or SMTP changes. Retain the existing verified email sender during migration.
- Pending: public access without Vercel authentication, website redeployment, login on new origin, fresh password setup/recovery for an existing invitee, new invitation delivery and acceptance. Existing links pointing to the old domain may remain blocked. Branded mail migration deferred until access is working.
- Source baselines matched to current GitHub blob hashes. Local syntax and ZIP checks performed; no live deployment test performed by this patch.
- Backlog: rename Worldroot Art to The Artisan's Corner (retain internal `art` division ID); add The Bazaar storefront tab and future direct sales. Neither branding change is included in this patch.

## [0.4.3] — Skadiworx backend integration (prepared, 2026-12-10)
- Added `skadiworx` to role/project constraints, founder role management and invitation provisioning; existing access policies and founder safeguards remain unchanged.
- Added Skadiworx to administration division cards, project/role/invite selectors, creator dashboard labels, and creator portal links.
- Updated the existing `worldroot-invite` Edge Function allowlist. Canonical origin remains `https://worldroot-rgnk.vercel.app`; admin interface now explains mismatches before sending.
- Migration: `setup/06-skadiworx-integration.sql`; read-only verification query included. Optional founder developer role; no automatic project transfers or new role types.
- Resend: DNS records manually added and reported verified; overall sending readiness, new sender and external invitation test still pending. Keep invitation switch false until ready.
- Source baselines matched against GitHub; syntax and package checks performed locally. Live migration, Edge Function deployment and multi-user tests pending.

## [0.4.2] — Public division branding (prepared, 2026-12-10)
- Added Skadiworx as the sixth public division; internal division page and external website links.
- Added the supplied Records and Skadiworx logos as clickable homepage division cards and division-page emblems.
- Updated public footers, About page, and the distinction between gaming and general software. Kept Mythgraven/Aeridane hierarchy intact.
- Public website only; database division constraints, admin/invitation roles, project access and enhanced dashboard are unchanged and deferred to a coordinated backend release.
- v0.4.1 Edge Function deployment and disabled-invitations response confirmed by user; live external invitations and security testing remain pending.
- Verified baseline Git blob hashes, local routes, asset formats and ZIP integrity; live deployment not tested.

## [0.4.1] — Creator invitations (prepared, 2026-12-10)
- Added founder-only invitation form, server-side Edge Function, atomic profile/initial-role provisioning and invitation acceptance indicators.
- Extended password setup to accept verified invitation callbacks in addition to recovery callbacks.
- Added preflight checks for existing accounts, explicit sending enable switch, partial-success guidance, and audit entry on successful provisioning.
- Migration: `setup/05-creator-invitations.sql`. Edge Function: `worldroot-invite`. No new browser secrets or modifications to existing project records.
- Validation: source syntax checked; deployment, live delivery, database execution and non-founder rejection still require testing.
- Deferred: public creator IDs, invitation resend automation, branded email templates, multiple roles at invitation time, division leadership. Existing role editor handles extra assignments.

## [0.4] — Founder administration (live confirmed 2026-12-10)
- Added founder registry, protected founder role, command center, creator directory, account activation, role administration, division overview, project creation/editing/assignment and recent activity log.
- Migration: `setup/04-founder-admin.sql`.
- Installation issue: dashboard initially rejected access because migration objects were absent; executing the migration resolved the issue.
- User confirmed administration access and real projects visible in creator dashboard. Eight project cards were visible in the supplied screenshots. Full multi-user permission and mutation audit still pending.

## [0.3.2] — Password recovery (live confirmed 2026-12-10)
- First-time password setup and reset using verified email links; recovery redirects to `password.html`; password confirmation and minimum length check.
- Added separate non-persistent recovery client and global sign-out attempt after reset.
- Supabase default email rate limit and SMTP timeouts encountered. Resend configured; later delivery and completed password setup confirmed by user and dashboard screenshot.
- External delivery to new creators not yet verified; sender domain outstanding.

## [0.3.1] — Password login
- Email/password primary login with optional magic-link fallback, mobile autofill support.
- Existing founder and profile preserved. Password login confirmed in the subsequent authentication milestone.

## [0.3] — Creator profiles
- Editable private identity, alias, pronouns, headline, focus, biography, website/portfolio links and private avatar storage.
- Migration: `setup/03-creator-profiles.sql`.
- User confirmed profile editing, photo upload and photo persistence. Public profile publishing not implemented.

## [0.2] — Creator portal foundation
- Invitation-only auth, active creator profile, division roles, assigned projects, milestone dashboard and row-level access rules.
- Migration: `setup/01-portal-schema.sql`; founder provisioned using admin SQL after creating the auth account.
- User confirmed live sign-in and seven assigned roles.

## [0.1] — Public website
- Worldroot home, Publishing, Gaming, Productions, Records, Art, Our Worlds, News, About and Creator Portal placeholder.
- GitHub + Vercel deployment; fixed root directory configuration (`worldroot-site`).
- Mythgraven correction patch: Mythgraven is the overarching setting; Aeridane is a world within it. Updated public worlds/home/publishing copy in a separate patch; live correction not independently verified here.

## Open issues / upcoming work
- Verify sending domain, external invitations, non-founder access denial, account deactivation, project membership isolation and avatar isolation before external onboarding.
- Disable tracking on authentication email links, retain invitation-only signups, check recovery after provider changes.
- v0.4.4: compact project dashboard, filters, active/published separation.
- v0.4.5: individual project workspaces, progress, milestones/calendar, IP and rights classification.
- v0.5: Publishing Desk; v0.6: manuscript/assets; v0.7: editorial workflow; v0.8: Mythgraven lore/canon; v0.9: other division workspaces; v1.0: integrated portal.
- Additional roadmap: MFA, device sessions, public profile approvals, branded auth emails, stable human-facing creator IDs, automated invitation recovery/resend.

## Release entry template
- Version / date / status (prepared, deployed, verified)
- Added / changed / fixed
- Files changed / migration order / backend settings
- Validation evidence and known issues
- Rollback procedure / next steps

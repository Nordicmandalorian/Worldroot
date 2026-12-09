# WORLDROOT — Website v0.1
**One Tree. Infinite Roots.**

A responsive, dependency-free static website for the Worldroot creative umbrella. No paid hosting, JavaScript framework, build process, database or API keys are required. All links and assets use relative paths, so the site works in a GitHub Pages project repository or at a custom domain later.

## Publish using GitHub Pages
1. Extract the ZIP. Inside `worldroot-site`, upload **all contents** (including `assets`, `index.html`, all other HTML files and `.nojekyll`) to the root of your GitHub repository. Do not upload only the ZIP or put `index.html` inside an extra nested folder.
2. Commit the files to your `main` branch.
3. In repository Settings → Pages, select Deploy from a branch, choose `main` and `/ (root)`, and save. If your repository uses another default branch, select that branch instead.
4. GitHub Pages will display the site URL after deployment. No custom domain has been configured. You can set one later.

To preview locally, open `index.html` or run `python -m http.server 8000` inside the folder and visit `http://localhost:8000`.

## Site map
- `index.html`: homepage and division directory
- `publishing.html`: Worldroot Publishing / Worldroot Books; searchable, filterable catalog and author section
- `gaming.html`: Nidhogg Gaming (software and games content areas)
- `productions.html`: Worldroot Productions (film production beta)
- `records.html`: Worldroot Records
- `art.html`: Worldroot Art
- `worlds.html`: Aeridane and Mythgraven
- `news.html`: introductory project updates
- `about.html`: mission, founder and branding
- `creator.html`: future portal information, intentionally no authentication
- `404.html`: fallback page

## Customize
- `assets/css/site.css`: palette and layouts; variables at top. Forest #101C15, evergreen #1C3023, obsidian #101010, gold #C49A45, warm ivory #F5F0E6, rootwood #63452D, silver sage #A3AD9F.
- `assets/js/site.js`: responsive menu and catalog search/filter. No tracking or external libraries.
- `assets/img/`: original parent logo, transparent cropped parent emblem for dark backgrounds, favicon and publishing marks. The parent emblem is derived from the supplied original, with the light background removed and wordmark set as HTML for contrast. The original logo is retained separately.
- Add/update books by copying a `catalog-card` in `publishing.html`; use `data-status="published"` or `data-status="development"`. Change search/status choices in the same HTML file if new states are needed.
- Update the shared header/footer in each page if changing navigation. All division-specific graphics other than the supplied parent and publishing logos are simple temporary SVG icons, not official logos.

## First-release decisions and limitations
- Worldroot is treated as the parent brand, not asserted to be a legally incorporated company. Worldroot Books is treated as the reader-facing catalog within Worldroot Publishing.
- Nidhogg Gaming currently includes software as a proposed content area; the relationship to Nidhogg Works, and Worldroot Records / Worldroot Art naming, should be confirmed before publication.
- Aeridane and Mythgraven are displayed as creative properties. No unapproved lore or manuscripts are published.
- The catalog includes Tides of Betrayal as published and selected future projects as in development. No release dates, prices, purchase links, official cover art, contributors or project availability were invented. The link to darinjepsen.com is the founder's author website, not a verified checkout page.
- No store checkout, payments, newsletter signup, contact form, authentication, manuscript upload, royalty reporting or private creator data. A GitHub Pages site is public; never commit credentials, contracts, private author information or unpublished manuscripts to it.
- The newsroom contains undated introductory highlights, not a live news feed. Future division offerings are proposals, not claims of active services.
- No domain or trademark availability checks performed, no analytics, no legal terms or privacy policy yet. Review copy, branding, catalog and naming before launching publicly.

## Future phases
1. Confirm final division hierarchy, identities, release information and contact channels.
2. Add approved book covers, creator profiles, purchase links and media assets; expand the editorial/news workflow.
3. Add commerce and media integrations when ready.
4. Build the creator portal on a secure backend with individual accounts, role-based access, private storage, audit logs and tested authorization. Keep it separate from public static content.

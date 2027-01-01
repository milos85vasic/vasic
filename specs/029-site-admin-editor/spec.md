# Feature Specification: milosvasic.ru admin account and CV / cover-letter editor (stage 0 LAN, stage 1 public)

| | |
|---|---|
| **Revision** | 2 (2027-01-01) |
| **Feature Branch** | `029-site-admin-editor` (planning branch `task/spec-029-site-admin-editor`) |
| **Created** | 2026-12-31 (revised 2027-01-01) |
| **Status** | Draft for review (spec and tasks only; NO code, NO plan, NO ingress, NO change to the live site) |
| **Roadmap-Item** | `VSC-436` |
| **Release** | Ships AFTER 0.1.0, as 0.2.0 or the next release the operator names; nothing here enters 0.1.0 |
| **Input** | Operator answers of 2026-12-31 (below); design note `DESIGN-ADMIN-CV-EDITOR-2026-12-31` (held outside the repository); the shipped CV and cover-letter data model `_content/career/` and renderer `_tools/career/render/`; `docs/governance/pr-delivery.yaml` |
| **Numbering** | `FR-nnn` and `SC-nnn` are local to this spec directory (the umbrella convention) |

> **Public repository.** This file carries no host name, address, port, firewall rule, certificate path or key location, and no credential. The account name and password are referred to only as the env-var names `ADMIN_USERNAME` and `ADMIN_PASSWORD`. Host-security detail goes into private documents only.

## Operator decisions this spec follows (not re-opened)

| # | Decision |
|---|---|
| D1 | Architecture **A staged through C**: stage 0 is a LAN-only editor that publishes by pull request; stage 1 is the same service on a separate public admin origin. |
| D2 | The public stage runs on a **rented small VPS the operator supplies**. Until the operator supplies the VPS, the DNS record and the certificate path, **no public ingress is built, configured or tested**. |
| D3 | The account `milosvasic` exists, with full view and edit of the site's editable content. The password lives only in a mode-0600 file outside every repository, is hashed with argon2id, must be changed at first login, and is treated as exposed because it was typed in a chat. |
| D4 | CV and cover-letter positions, dates and descriptions are editable only by the signed-in admin. Every CV and cover-letter PDF download and the cover-letter page are admin-only. Authentication is server-side; the client-side sealed console is not acceptable. |
| D5 | GitHub Pages and `.github/workflows/pages.yml` stay untouched and remain the only publisher of the public site. |
| D6 | No Firebase on server or console. Stack: Go + Gin + HTTP/3 + Brotli, hosted through the Containers module (section 11.4.76). |
| D7 | The scope answer "everything including live send" belongs to job_seeker (ADR 0028 there, NOT in force). This site has no send function and this spec adds none; this service has no application state and no `sent` state. The send rules (only the two human-approved callers of FR-027 write `sent`, no new path for admin or owner while no `Operator-Lifted:` line exists) are job_seeker's, in its ADR 0029. |
| D8 | Admin MUST be able to view and edit everything editable on this site, and the CV and the cover letter MUST be downloadable as PDF by the signed-in admin. |

## What exists today (measured by the design note; re-measure in the plan)

* `admin/console.html` unlocks sealed CV and cover-letter blobs in the browser with a passphrase; the blobs ship in a public repository. This is the pattern D4 rejects.
* CV and cover-letter PDFs per language and the cover-letter page are public today. D4 makes them admin-only, which REMOVES public content.
* CV data is `career.profile.v1` plus per-language YAML; PDFs come from a LuaLaTeX renderer with a reproducible build; a driver script builds the CV PDFs for every language.

## User stories

* **US1 (P1) Stage 0 editor.** On the home network the admin signs in, edits positions, dates and descriptions of the CV and the blocks of the cover letter in any of the 15 languages, previews, and exports PDFs.
* **US2 (P1) Publish by pull request.** An explicit "publish" writes the data files and opens a pull request against the site repository; nothing reaches the live site until a human-reviewed merge, and Pages builds it exactly as it does today.
* **US3 (P1) Admin-only reading.** Cover-letter page and every CV and cover-letter PDF are served only to the signed-in admin.
* **US4 (P2) Stage 1 public admin origin.** After the operator supplies the VPS, the same service answers on a separate admin origin; the public site's origin and files are unchanged.
* **US5 (P2) Retire the sealed console.** After the new login passes its gates, the old client-side console is retired by a separate, operator-confirmed PR (section 11.4.122).

## Functional requirements

* **FR-001**: Every route that reads, lists, edits, restores, exports or publishes CV or cover-letter content, and the cover-letter page, MUST refuse any request without a valid full server-side session of the admin role (401 or redirect to login; never 200, never a body byte). The route set MUST be enumerated from the router at test time.
* **FR-002**: The account is seeded from `ADMIN_USERNAME` and `ADMIN_PASSWORD`, read at runtime from a file whose path is in the env var `ADMIN_ENV_FILE`; the file MUST be a regular file with mode 0600, else the service refuses to start (exit 2). Because the value was exposed in a chat, rotating it before seeding is a MUST: seeding refuses (exit 2) a file not carrying a `ROTATED=1` marker written by the operator after replacing the value, unless a separate first-registration token, read by env-var name, is also presented. The value is never in argv, a unit file, a log, an image layer, a build argument, an audit row or a tracked file.
* **FR-003**: The password is stored as argon2id with parameters kept beside the hash; the account is created with `must_change_password=true`; a full session needs the changed password plus a second factor (passkey with user verification; recovery codes as the fallback, no mail reset); the pre-authentication session can only change the password and enrol the factor.
* **FR-004**: Sessions are server-side with a 256-bit id and a `__Host-` cookie (`Secure`, `HttpOnly`, `SameSite=Strict`), idle and absolute timeouts, CSRF protection on every state change, and re-authentication before a full-CV export, a password change or a factor change.
* **FR-005**: Login MUST be rate limited per account and per source with backoff and lockout, constant-time compared, and return the same error for an unknown user and a wrong password; each attempt writes one audit row without any secret.
* **FR-006**: Content is stored as immutable revisions (parent, author, time, canonical JSON, SHA-256); restore creates a new revision; a stale parent is refused with 409; every action writes a hash-chained audit row holding hashes only.
* **FR-007**: Positions carry employer, title, location, start month, end month or current, description, bullets and visibility, with the validation rules and numeric defaults of the job_seeker spec 003 (FR-402 there: description 4000 characters, 12 bullets of 400, employer, title and location 120); cover letters are ordered typed blocks per language.
* **FR-008**: The data model MUST round-trip losslessly to `career.profile.v1` and the per-language YAML; an export followed by an import yields equal canonical JSON.
* **FR-009**: Edits to the English master mark other languages stale; the service never machine-translates on save. A test MUST export a stale-language revision and require the `X-Stale-Language: true` header and PDF bytes identical to the non-stale render.
* **FR-010**: PDF export calls the EXISTING renderer with a serialised document model, never a TeX string built from user text, in a one-shot container with no network, a read-only root, resource and time caps and shell escape off; identical input gives identical bytes; the response carries the SHA-256, `no-store`, `nosniff` and a `Content-Disposition`.
* **FR-011**: The cover letter has one source and two views, an HTML page and a PDF; their extracted text MUST be equal after whitespace normalisation.
* **FR-012**: "Publish" MUST regenerate the repository data files and open a pull request through the delivery rule (task branch, one PR, merge by an independent reviewer); the service MUST NOT push to `main` and MUST NOT merge.
* **FR-013**: Stage 0 listens only on the LAN and adds no public listener, route or DNS record. Stage 1 is specified here but its build starts only after the operator supplies the VPS, the DNS record and the certificate path; until then every stage 1 task is blocked, not skipped.
* **FR-014**: Stage 1 MUST be a separate origin; `__Host-` cookies keep the session off the public origin; the public site's origin, files and `pages.yml` are byte-identical before and after.
* **FR-015**: Withdrawing the public CV and cover-letter downloads and the public cover-letter page (D4) is a SEPARATE pull request against the site repository, opened only after the admin service passes its live gates and the admin can export every file the public site offered today; the PR names every removed path. Git history keeps the old files; this spec does not claim they are erased.
* **FR-016**: The service MUST serve HTTP/3 and Brotli.
* **FR-017**: The cover-letter page of milosvasic.ru MUST be visible to the logged-in admin only; an anonymous or non-admin request to it MUST receive no cover-letter content. The page and the PDF of FR-011 share one source.
* **FR-018**: The admin MUST be able to view and edit everything editable on the site (every CV and cover-letter position, date, description, block and language, and every setting the service holds); a test MUST fail when an editable object class has no admin read route and no admin write route. Write routes MUST NOT accept state-transition fields and MUST NOT change the listener, authentication policy, session limits or publish target; an edit after a publish pull request is opened MUST make that pull request stale and re-publishable only by a new explicit publish. **Role edits are bounded:** wherever the service lets the admin edit users or roles, an `admin` or `owner` session MUST be refused (named error, audit row) when it grants the `member` role or any of the permissions approve, assert-fact, live mode, handoff or send to any account including `milosvasic`; a test MUST fail when that refusal is missing (the matching job_seeker rule is FR-416 and SC-317 of `specs/003-admin-cv-editor` in the private job_seeker repository).
* **FR-019**: The CV PDF and the cover-letter PDF MUST each be downloadable by the admin, for the current and any past revision, in every language (FR-010).
* **FR-020**: The service MUST contain no code path that sends or submits a job application, and no feature of this spec may add one.

## Machine-verifiable success criteria

Each criterion has a paired mutation; exit codes: 0 holds, 1 finding, 2 could not determine, and 2 is never a pass.

| Id | Criterion | Evidence |
|---|---|---|
| SC-001 | Anonymous, wrong-role and expired-session requests to every enumerated CV and cover-letter route return 401, 403 or a login redirect with no content bytes. Mutation: remove the auth middleware in a throwaway copy; the test fails. | route matrix captured by a live run |
| SC-002 | After seeding and a full test run, the in-memory fingerprint of the secret file is found nowhere in the database, logs, image layers or tracked files, and is never printed. | leak gate rc 0; planted-secret mutation rc 1 |
| SC-003 | Seeding refuses a 0644 file, a symlink, a wrong owner and a missing variable with exit 2. | four captured exits |
| SC-004 | First login lands on the forced change; edit, export and page routes stay refused until the change and the second factor are done. | browser run recording |
| SC-005 | After N wrong attempts the correct password is still refused during lockout; unknown-user and wrong-password responses have equal bodies and a timing difference inside a stated bound. | probe output |
| SC-006 | Response header capture shows `__Host-` prefix, `HttpOnly`, `Secure`, `SameSite=Strict`; a POST without a CSRF token returns 403. | `curl -i` capture |
| SC-007 | Edit a date and a description: revision count +1, old revision byte-identical, restore yields a new equal revision, audit chain verifies and breaks when one row is altered. | live run and mutation; the verifier command is UNCONFIRMED until the plan names it |
| SC-008 | Export then import equals the original canonical JSON for all 15 languages. | diff empty |
| SC-009 | A marker in every field appears in the `pdftotext` output; two renders have equal SHA-256; a TeX and HTML payload corpus appears as literal text and spawns no process or file read outside the render directory. | tool output, container audit |
| SC-010 | The cover-letter page text equals the `pdftotext` text of the cover-letter PDF. | diff empty |
| SC-011 | `ar`, `fa`, `zh`, `ja`, `ko` revisions pass the existing six-mode extraction oracle. | oracle output |
| SC-012 | The publish step produces a pull request whose changed files are exactly the edited data files; no push to `main`, no merge by the service. | PR file list and refused-push probe |
| SC-013 | Public site not regressed by stages 0 and 1: the Pages build manifest before and after is identical, every sitemap URL answers 200 before and after, the sha256 of `pages.yml` is unchanged and the Pages API still reports a workflow build. | before and after captures |
| SC-014 | `curl --http3` negotiates h3; `Accept-Encoding: br` returns `Content-Encoding: br`. | captured headers |
| SC-015 | Stage 0 opens no public listener: the listener inventory has no wildcard public bind and DNS holds no new record. | inventory diff, DNS query |
| SC-016 | Before the withdrawal PR of FR-015 merges, the admin exports every file the public site offered; the PR's removed-path list equals the measured public download list. | two lists, diff empty |
| SC-017 | The admin has a read route and a write route for every editable object class (FR-018) and a PDF download for CV and cover letter (FR-019); a viewer gets 401 or 403 on all of them. Mutation: drop one route; the test fails. | per-class matrix captured live |
| SC-018 | The route table and the module imports contain no application-send path (FR-020). Mutation: add one; the check fails. | route inventory and import scan, rc 0; mutation rc 1 |
| SC-019 | A seeded-password login gives NO full session: with the password alone every route except change-password and factor enrolment refuses; seeding refuses a file without the rotation marker and without a token. Mutation: grant a full session after the password step, drop the precondition; each test fails. | route matrix and seeding exits captured live |

## Out of scope

* Buying or configuring the VPS, DNS and certificates (operator action; D2).
* Option B (edge proxy on the apex domain): rejected by D1 because of outage risk.
* Anything in `workshop`, `ai_interviewing` or `monetization`; any gitlink bump.
* A plan, research and data-model document: they follow `/speckit-plan`.

## Open questions with defaults (nothing blocks)

| Q | Question | Default taken |
|---|---|---|
| Q3 | Location of the service code: a new private repository, or `_tools/` in the umbrella? | new repository under the owning organisation; the umbrella holds only the spec and the submodule pin |
| Q6 | Retire the sealed `admin/console.html`? | yes, after the new login passes SC-001..SC-007 (US5), by its own PR |
| Q9 | Second factor | passkey on two authenticators plus offline recovery codes |
| Q10 | Rotate the exposed password before first use | yes, and force a change at first login |
| Q11 | Languages | all 15 visible, stale-marking only |

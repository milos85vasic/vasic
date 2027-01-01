# Tasks: milosvasic.ru admin account and CV / cover-letter editor

| | |
|---|---|
| **Revision** | 2 (2027-01-01) |
| **Epic** | `VSC-436`. Spec `specs/029-site-admin-editor/spec.md` |
| **Rule** | Ships AFTER 0.1.0 (0.2.0 or next). Test tasks first (section 11.4.224); one PR per task with one `Roadmap-Item: VSC-436`; no task touches `.github/workflows/pages.yml`, `workshop`, `ai_interviewing`, `monetization` or any gitlink. |

## Stage 0 (LAN only)

- [ ] SA-T001 [Test] Router-enumerating refusal test with paired mutation (FR-001; SC-001)
- [ ] SA-T002 [Test] Secret-leak gate and seeding refusals with mutations (FR-002; SC-002, SC-003)
- [ ] SA-T002a [Test] Pre-authentication session limits, limiter and lockout, forced change, rotation precondition, password alone gives no full session (FR-002..FR-005; SC-005, SC-019)
- [ ] SA-T003 Account seeding, argon2id, forced change, second factor, sessions, limiter (FR-002..FR-005)
- [ ] SA-T004 [Test] Revision, audit chain, import-export round trip (FR-006, FR-008; SC-007, SC-008)
- [ ] SA-T005 Position and cover-letter model, editor pages, stale marking (FR-007, FR-009)
- [ ] SA-T006 [Test] PDF marker, reproducibility, injection corpus, RTL and CJK (FR-010; SC-009, SC-011)
- [ ] SA-T007 One-shot renderer job through the Containers module and export route (FR-010)
- [ ] SA-T008 Cover-letter page and text-equality test (FR-011; SC-010)
- [ ] SA-T009 Publish by pull request, refused direct push (FR-012; SC-012)
- [ ] SA-T010 Public-site no-regression captures before and after (FR-014; SC-013, SC-015)
- [ ] SA-T011 HTTP/3 and Brotli probe (FR-016; SC-014)
- [ ] SA-T012 [Test] Admin read and write route per editable class, PDF download, no send path in routes or imports (FR-017..FR-020; SC-017, SC-018)

## Stage 1 (BLOCKED until the operator supplies the VPS, the DNS record and the certificate path)

- [ ] SA-T020 Separate admin origin on the VPS, cookies scoped to it (FR-013, FR-014)
- [ ] SA-T021 Live run of SC-001..SC-019 on the public origin, independent verification

## Retirement (own PRs, operator-confirmed)

- [ ] SA-T030 Withdraw public CV and cover-letter downloads and page after the admin export check (FR-015; SC-016)
- [ ] SA-T031 Retire the sealed `admin/console.html` (US5; section 11.4.122)

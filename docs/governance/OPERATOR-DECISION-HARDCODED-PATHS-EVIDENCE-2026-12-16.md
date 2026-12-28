# Operator decision: gate 0 exempts committed evidence/QA run-log directories

| Field | Value |
|---|---|
| Revision | 2 |
| Recorded | 2026-12-16 |
| Decision date | 2026-12-16 (operator instruction in session; identifier UNCONFIRMED) |
| Instrument | `scripts/audit-hardcoded-paths.sh` (registered as `hardcoded-paths`, proof `--prove-failure`) |
| Scope | the umbrella and every swept owned submodule, each judged against ITS OWN repository root |

Amended 2026-12-28: submodule files listed at their exact count in `.hardcoded-paths-baseline-allow` no longer fail, `docs/Issues.*`,
`docs/Fixed.*` and `docs/mission` included. See [the baseline decision](OPERATOR-DECISION-HARDCODED-PATHS-BASELINE-2026-12-28.md).

## The decision

Committed QA and evidence RUN LOGS record the absolute host paths of the run that produced them. Rewriting one would
falsify the record. The operator decided: exempt evidence/QA log DIRECTORIES by prefix, not code, and never silently.

## What is exempt, exactly

A file is exempt only when BOTH hold:

1. its path relative to its own repository root starts with `docs/qa/` or `evidence/`
   (`EVIDENCE_EXEMPT_RE='^(docs/qa|evidence)/'`; anchored, so `src/evidence/` is NOT exempt), and
2. its extension is not executable source (`EVIDENCE_CODE_EXT`: sh bash zsh py rb pl go js mjs cjs ts tsx jsx java kt kts
   c h cc cpp hpp rs php lua). A QA tool script under `docs/qa/` is code, not a log, and stays fully scanned. This
   carve-out is a judgement call added to honour "source code and scripts remain fully scanned"; deleting
   `EVIDENCE_CODE_EXT` widens the exemption to the pure prefix reading (measured effect 2026-12-16: 42 occurrences in
   32 files).

NOT exempt, and still failures: `docs/Issues.*`, `docs/Fixed.*`, `docs/mission`, every other `docs/` path, source,
scripts, configs, and everything not under those two prefixes.

## Why in the report step and not in `SKIP` or the allow-list

- `SKIP` deletes a file before the scan, so its hits could not be counted: the exemption would be silent.
- `.hardcoded-paths-allow` is per file; about 1,100 entries would each hide a file from the next reader and a new log
  would fail until listed. No allow-list line is added by this change, so `zero-gap-guard-checks.sh` has nothing to
  demand a waiver for.
- The report-step form reads every file, counts every exempt hit per repository, and prints the totals on EVERY run
  (also when 0): `evidence directories (docs/qa/, evidence/) exempt by operator decision 2026-12-16: N occurrence(s) in M file(s)`.

Precedence: allow-list (keeps its allowed/baselined line), then third-party NOTE, then this exemption.

## Proof

`bash scripts/audit-hardcoded-paths.sh --prove-failure` cases E0-E9: the exemption line always prints (E0); a docs/qa
log and an evidence log are exempt and counted (E1, E2, E7 for a swept submodule); a script under docs/qa, a nested
`src/evidence/`, `docs/Issues.md` (root and submodule) and submodule source are still caught (E3, E4, E5, E8, E9); an
exempt log never hides a real violation beside it (E6). Withdrawing the exemption (making the regex never match) makes
E1, E2 and E7 fail, measured 2026-12-16.

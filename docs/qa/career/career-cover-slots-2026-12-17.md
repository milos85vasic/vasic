# Career engine - per-posting cover (JSK-T160, umbrella half) (2026-12-17)

`python3 _tools/career/career.py cover --set DIR --area A --lang L --company C --role R --date YYYY-MM-DD` renders the existing fixed
cover with the locale's own `tmpl.cl.subject` filled with `<role> - <company>` and the printed date set to the send date (no
generated prose, all 15 locales). Real PDF gates + extracted-text check (company exactly once, role present, no placeholder), then
the cover and its source replace the set's files and that one manifest entry is rewritten (company, role, cover_date, gate, sha256,
bytes); manifest written last and atomically, under the build lock. Exit 0 installed, 1 gate refused (set unchanged), 2 cannot proceed.
The set must be a copy of a full build outside the checkout (or in the private overlay dir); `.cache-career` is refused.
One cover slot exists per (area, language): rendering for another posting replaces it and job_seeker refuses the stale draft.

## Evidence (this session, 2026-12-18; files in `docs/qa/career/t160/`)

| Check | Result | File |
|---|---|---|
| RED before the change (`test_posting_cover` against main) | fails: `career: invalid choice: cover` | `posting-cover-red-before.txt` |
| `test_posting_cover` with the change, job_seeker checkout present, real Go validator test NOT skipped | 11 tests OK, rc 0 | `posting-cover-tests-green.txt` |
| `test_manifest_contract` (real job_seeker templates validator, 0 skipped) | 11 tests OK, rc 0 | `manifest-contract-tests-green.txt` |
| `test_pdf_pipeline` on main (baseline) | 6 failures (4 LaTeX scripts zh/ja/ko/hi, 2 RTL ar/fa: heading-recognition) | `pdf-pipeline-baseline-main.txt` |
| `test_pdf_pipeline` with the change | the same 6 failures, nothing new | `pdf-pipeline-with-change.txt` |

The 6 `test_pdf_pipeline` failures exist on unmodified main and are not touched by this change; they are recorded, not fixed here.
Companion half (the validator reload): vasic-digital/job_seeker, `internal/templates` `Store` re-reads the manifest.

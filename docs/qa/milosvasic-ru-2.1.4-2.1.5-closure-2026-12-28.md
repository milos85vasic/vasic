# milosvasic.ru 2.1.4 and 2.1.5: closure evidence (2026-12-28)

| | |
|---|---|
| **Document** | `docs/qa/milosvasic-ru-2.1.4-2.1.5-closure-2026-12-28.md` |
| **Revision** | 2 |
| **Created** | 2026-12-28 |
| **Items** | VSC-500, VSC-501, VSC-527, VSC-528, VSC-529, VSC-530 (roadmap VSC-436) |
| **Measured on** | the live site at v2.1.5, site `main` `3416818b24d3`, umbrella `main` `50a49a26288c` |

## Releases

| | v2.1.4 | v2.1.5 |
|---|---|---|
| Tag commit | `832eead30cff` | `906a26c6fe3a` |
| Merge commit | `3b71d98ea189` (PR 33) | `300b2b0a14f3` (PR 35) |
| Pages run | 52196172182, success | 52226385597, success |
| Live sitemap URLs answering 200 with the version footer | 690 of 690 | 705 of 705 |
| Playwright, chromium, local build of the tagged commit | 349 passed | 384 passed |
| Cover-letter spec against the live site, chromium | not applicable | 36 passed |

Both tags were read back on GitHub and GitFlic. Each release page answered 200 before the merge.

## Items

| Item | Criterion | Measured |
|---|---|---|
| VSC-500 | v2.1.3 tag on every host, release page 200, live CV URLs current | tag `3ced8c45d0ee` on GitHub and GitFlic; release page 200; `check_unlinked_cv_pdfs.py --base-url https://milosvasic.ru` exits 0 |
| VSC-501 | the wrong Hindi spelling is gone | site: only in `CHANGELOG.md`; Hindi CV PDF: 0; live Hindi Android page: 0; umbrella: only in recorded evidence under `docs/qa/`, which is not rewritten |
| VSC-527 | Harness 05/2021 - 07/2022 everywhere | `profile.yaml`: 2021-05, 2022-07; `pdftotext` of all 17 live CV PDFs: both dates present, 12/2024 in none |
| VSC-528 | Increment Loop listed from 09/2023 | `profile.yaml`: 2023-09, no end; name and date in all 17 live CV PDFs; `test_unlinked_cv_pdfs.py` passes |
| VSC-529 | cover-letter PDFs gone | 404 for all 15 languages; the site repository names them only in `CHANGELOG.md` |
| VSC-530 | legacy letter sources gone | `git ls-files` finds 0 under `downloads/src/cover-letter` |

## Follow-ups registered

| Item | Source |
|---|---|
| VSC-560 | review of site PR 35: language switcher on letter and expertise pages |
| VSC-561 | review of site PR 35, round 3: view-transition message, runs with and without the rule |
| VSC-562 | reviews of umbrella PRs 233 and 242: test gaps, wording, stale test-bank text |
| VSC-563 | review of site PR 35: language levels, needs an operator answer |

## Not closed: VSC-531, the translation review record

`/cover-letter/` and the 14 language pages answer 200, but the item stays open. Canon 11.4.256 wants a stored verdict with
scores and issues per language before a translation ships. Site v2.1.5 shipped without one.

- The letters were machine translated with DeepSeek and then corrected by agents by hand. 11.4.256(e) sends a failed text back
  through the pipeline instead.
- Three review rounds on site PR 35 compared all 14 letters with the English text and found errors, which were fixed. They gave
  one verdict for all letters, not one per language: [round 1](https://github.com/milos85vasic/milosvasic.ru/pull/35#issuecomment-8134739139),
  [round 2](https://github.com/milos85vasic/milosvasic.ru/pull/35#issuecomment-8134787315),
  [round 3](https://github.com/milos85vasic/milosvasic.ru/pull/35#issuecomment-8139378601).
- The 14 Increment Loop texts of site v2.1.4 were written by an agent and have no such record either.

## Not proven here

- No native speaker has read the translated letters or the Increment Loop texts. That stays open in VSC-510; the reviews above were done by an agent.
- Firefox and webkit were not run for either release.
- VSC-502 stays open: the Kazakh pages show an English fallback, not a Kazakh text.

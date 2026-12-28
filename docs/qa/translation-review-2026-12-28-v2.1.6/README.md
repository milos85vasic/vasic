# Translation review record for site v2.1.6 (2026-12-28)

| | |
|---|---|
| **Document** | `docs/qa/translation-review-2026-12-28-v2.1.6/README.md` |
| **Revision** | 1 |
| **Items** | VSC-531, VSC-510 (roadmap VSC-436) |
| **Reviewed** | the corrected cover letters in nine languages, and the German and Japanese Increment Loop texts, as prepared for site v2.1.6 |
| **Follows** | `docs/qa/translation-review-2026-12-28/` (site v2.1.5) |

## Deviation from canon 11.4.256(e): read this before approving the release

Canon wants every correction to come from the translation engine (HelixTranslate), never from a hand edit. **Of the 74 changed
strings, 40 are hand edits.** They use the corrections of the previous review, some with small changes. 27 are engine output
and 7 are engine wording with a name or a grammatical form kept. All 15 Kazakh changes are hand edits.

The cause is that the engine had one working route that day (tracker item "HelixTranslate: only one translation route works"):

| Provider and model | Result |
|---|---|
| groq `llama-3.3-70b-versatile` (canonical) | 404, model not available |
| mistral `mistral-large-latest` (canonical fallback) | 403, not in the subscription; smaller models 429 |
| deepseek `deepseek-chat` | 401, the configured key is invalid |
| cohere `command-a-03-2025` | works. Usable for de, tr, ja and mostly ru; wrong words and broken grammar in kk and be; mixed in fa, ko, ar |

## Verdicts

- **A**: `review_translation.py` of the constitution, provider groq, model `openai/gpt-oss-120b`.
- **B**: one Claude Opus 5.6 agent per language, each in a directory that held only the English and its own language.
- **Neither is a native speaker**, and Claude also made the hand edits, so B alone is not a second model for them. Native review stays owed
  in VSC-510.

A text is PASS only when both say PASS. A cell of B is verdict, accuracy/fluency/completeness, then major + minor issues.

| Lang | Letter A | Letter B | Loop A | Loop B | engine | adapted | hand edit |
|---|---|---|---|---|---|---|---|
| de | PASS (4 of 4 runs) | PASS 4/4/5, 0 + 5 | PASS | PASS 5/4/5, 0 + 3 | 7 | 0 | 4 |
| fa | PASS | PASS 4/4/5, 0 + 3 | unchanged | unchanged | 2 | 1 | 2 |
| kk | PASS | PASS 4/4/5, 0 + 4 | unchanged | unchanged | 0 | 0 | 15 |
| ko | PASS | PASS 4/4/5, 0 + 6 | unchanged | unchanged | 4 | 1 | 4 |
| tr | PASS | PASS 4/4/5, 0 + 6 | unchanged | unchanged | 3 | 3 | 1 |
| ar | PASS (4 of 5 runs) | PASS 4/4/5, 0 + 3 | unchanged | unchanged | 2 | 0 | 5 |
| be | PASS | PASS 4/4/5, 0 + 3 | unchanged | unchanged | 2 | 1 | 4 |
| ru | PASS | PASS 5/4/5, 0 + 4 | unchanged | unchanged | 4 | 0 | 3 |
| ja | PASS | PASS 5/4/5, 0 + 2 | PASS | PASS 5/4/5, 0 + 2 | 3 | 1 | 2 |

One JSON file per language holds the verdicts, the open minor issues, and each changed string with its origin. `engine-output.jsonl` holds
what the engine returned, and `reviewer-a-runs.jsonl` every run of A that is named below.

### Reviewer A is not stable

A gave different verdicts for the same text. Where it said FAIL, the text was changed or judged again by a rule fixed before the
repeat runs: five runs, the majority counts.

| Text | Runs of A | What followed |
|---|---|---|
| German letter, first version | FAIL: "Staff Software Engineer" and "Head of Mobile Development" left in English | both changed to German; then 4 of 4 PASS |
| German Increment Loop, first version | 3 FAIL, 1 PASS: "Software Engineer" left in English | changed to `Softwareentwickler (auf Vertragsbasis, Teilzeit)` in the CV and on the two pages; then PASS (one run) |
| Arabic letter | 1 FAIL, 4 PASS: the English title in brackets | unchanged |
| German Increment Loop as published in v2.1.5 (control) | 1 FAIL, 2 PASS | shows that the finding is not new |

The daily quota of A ended the series before five runs of each text. Errors (429) are not counted.

## How each defect was decided

| Defect | Decision |
|---|---|
| Capital letter after the comma of the salutation | fixed in de (lower case) and in be, kk, ru (exclamation mark) |
| "Staff Software Engineer" without a translation | fixed in ar, de, fa, kk, tr: translated title, English in brackets |
| "M.Sc." without the name of the degree | fixed in ar, be, fa, ja, kk, ko, ru, tr; German uses the abbreviation itself |
| "contract" written as fixed-term employment | fixed for three jobs in the German CV and two in the Japanese CV |
| "evaluation engine" as a computation engine, or an API that seems to belong to the engine | fixed in ar, be, fa, kk, ko, ru, tr |
| "I also ship with" written as "work with" | not changed: it claims less than the English, and nothing false |
| "over-the-air" word for word in be and ru | not changed: common in both languages; fixed in kk, where it suggests broadcasting |
| `Heute`, `Gegenwart`, `Yuno-Anwendung` in German | not changed: understandable, and the same form is used for other jobs |
| Style remarks (be, ru, ja, ko, tr and others) | not changed: listed as open minor issues in the JSON files |

**Not covered: es, fr, hi, sr, zh.** They passed the first review and were not changed. es, fr and sr still have "Staff Software Engineer"
without a translation, and sr has a doubtful salutation. That is the same defect as above, left for a later release.

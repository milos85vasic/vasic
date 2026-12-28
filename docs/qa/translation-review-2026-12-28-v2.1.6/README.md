# Translation review record for site v2.1.6 (2026-12-28)

| | |
|---|---|
| **Document** | `docs/qa/translation-review-2026-12-28-v2.1.6/README.md` |
| **Revision** | 3 |
| **Items** | VSC-531, VSC-510, VSC-566 (roadmap VSC-436) |
| **Reviewed** | the cover letters in eight languages, and the German and Japanese Increment Loop texts, as prepared for site v2.1.6 |
| **Follows** | `docs/qa/translation-review-2026-12-28/` (site v2.1.5) |

## What ships and what does not

The review of v2.1.5 led to 74 corrections. **Operator decision of 2026-12-28: ship only the 34 made by the translation engine.** The other 40
are hand edits, which canon 11.4.255(a) and 11.4.256(e) forbid, and are held back (VSC-566). All 15 Kazakh corrections are among them, so the
Kazakh letter stays as in v2.1.5.

**All nine letters keep some of the 40 errors**, also those with a PASS.

The 34 are 28 strings in eight letters, five CV lines (three German, two Japanese) and the Increment Loop entry of the German Android and
Mobile pages. A script compared each one with the engine answers: 28 stand in an answer as a whole (HTML entities, direction marks and one
Arabic vowel sign aside). For the other six, every inserted word
comes from one answer, and the rest of the sentence is the text already published.

## Read before approving the release

- **Three letters still have a FAIL from reviewer B: German, Korean and Kazakh.** 11.4.256(d) says a FAIL blocks the release, and canon gives no
  exemption ("No escape hatch"), so releasing is an explicit operator decision. The four
  errors behind the German and Korean FAIL are already live in v2.1.5; v2.1.6 neither adds nor fixes them. Their corrections are among the 40.
  - German: capital `Ich` after the comma of the salutation.
  - Korean: three wrong particles, `C++이`, `Retrofit와` and `Kotlin Multiplatform가`.
- **The engine route is a deviation.** 11.4.255 names groq `llama-3.3-70b-versatile` and mistral `mistral-large-latest`. Both answered with
  errors, so HelixTranslate ran with a Cohere model (`_tools/helixtranslate-local.sh`). No other engine was used.
- **The engine did not get the exact English of the site.** Each sentence was reworded to remove the ambiguity behind the error, for example
  "software package management ecosystems" for "package ecosystems". In rounds 2 and 3 product names were masked for most languages.
  An agent chose which answers to use. `engine-output.jsonl` has every text sent and every answer; its field
  `passed_script_check` says whether the answer had the wording that the agent expected.

| Provider and model (tracker item VSC-564) | Result on 2026-12-28 |
|---|---|
| groq `llama-3.3-70b-versatile` (canonical) | 404, model not available |
| mistral `mistral-large-latest` (canonical fallback) | 403, not in the subscription; smaller models answered 429 (seen, no log kept) |
| deepseek `deepseek-chat` | 401, the configured key is invalid |
| cohere `command-a-03-2025` | works. Usable for de, tr, ja and mostly ru; wrong words and broken grammar in kk and be; mixed in fa, ko, ar |

## Verdicts

- **A**: `review_translation.py` of the constitution, provider groq, model `openai/gpt-oss-120b`.
- **B**: one Claude Opus 5.6 agent per language, each in a directory that held only the English and its own language.
- **Neither is a native speaker.** Native review stays owed in VSC-510.

A text is PASS only when both say PASS. A cell of B is verdict, accuracy/fluency/completeness, then major + minor issues.

| Lang | Letter A | Letter B | Loop A | Loop B | shipped | held back |
|---|---|---|---|---|---|---|
| de | PASS | FAIL 5/4/5, 1 + 6 | PASS (3 of 3 runs) | PASS 5/4/5, 0 + 3 | 7 | 4 |
| fa | PASS | PASS 4/4/5, 0 + 5 | unchanged | unchanged | 3 | 2 |
| kk | unchanged | unchanged: FAIL in the v2.1.5 review | unchanged | unchanged | 0 | 15 |
| ko | PASS | FAIL 4/3/5, 3 + 2 | unchanged | unchanged | 5 | 4 |
| tr | PASS | PASS 4/4/5, 0 + 3 | unchanged | unchanged | 6 | 1 |
| ar | PASS | PASS 4/4/5, 0 + 7 | unchanged | unchanged | 2 | 5 |
| be | PASS | PASS 4/4/5, 0 + 4 | unchanged | unchanged | 3 | 4 |
| ru | PASS | PASS 5/4/5, 0 + 6 | unchanged | unchanged | 4 | 3 |
| ja | PASS | PASS 4/4/5, 0 + 4 | PASS | PASS 5/4/5, 0 + 2 | 4 | 2 |

One JSON file per language holds the verdicts, the open issues, the shipped strings and the held-back proposals. The version with all 74
corrections had a PASS from both reviewers in every language; those verdicts are in commit `a7679e4d` of this branch.

### Reviewer A is not stable

A gave different verdicts for the same text in some runs. `reviewer-a-runs.jsonl` holds the repeated runs. The letter runs in it are for
v2.1.5 and for the version with 74 corrections, not for the letters that ship; those had one run each.

| Text | Runs of A |
|---|---|
| German Increment Loop, first version | 3 FAIL, 1 PASS: "Software Engineer" left in English; the engine's `Softwareentwickler` is used since, then 3 of 3 PASS |
| German Increment Loop as published in v2.1.5 | 1 FAIL, 2 PASS |
| German letter, first version with all corrections | FAIL: two job titles left in English; the same titles are English in the letter that ships, and A passed it |
| Arabic letter with all corrections | 1 FAIL, 4 PASS |
| Arabic letter as published in v2.1.5 | 1 FAIL, 2 PASS; the FAIL claims a wrong company name that is not in the text |

## Still open after v2.1.6

- **The 40 held-back corrections** (VSC-566): they need a working engine route (VSC-564) and a new review.
- **Korean `계약직`** usually means a fixed-term employee, the same problem as `befristet` and `契約社員`. It is in the letter and in three CV jobs
  and needs a native speaker (VSC-510).
- **German `(Vertrag)`** for Svord Industries and TN-TECH on the expertise pages: literal, but not wrong.
- **es, fr, hi, sr, zh** passed the first review and were not changed. All five have a bare "M.Sc."; es, fr and sr also have
  "Staff Software Engineer" without a translation, and sr a doubtful salutation.

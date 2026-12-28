# Translation review record for site v2.1.6 (2026-12-28)

| | |
|---|---|
| **Document** | `docs/qa/translation-review-2026-12-28-v2.1.6/README.md` |
| **Revision** | 4 |
| **Items** | VSC-531, VSC-510, VSC-564, VSC-566 (roadmap VSC-436) |
| **Reviewed** | the cover letters in eight languages, and the German and Japanese Increment Loop texts and three CV lines, as prepared for site v2.1.6 |
| **Follows** | `docs/qa/translation-review-2026-12-28/` (site v2.1.5) |

## What ships and what does not

The review of v2.1.5 led to 74 corrections. **26 ship and 48 are held back**, by two operator decisions of 2026-12-28:

1. No hand edits: canon 11.4.255(a) and 11.4.256(e) forbid them. This holds back 40 corrections, all 15 Kazakh ones among them.
2. No letter that fails the review: German, Korean and Kazakh stay exactly as in v2.1.5. This holds back 8 more, the engine strings for the
   German (3) and Korean (5) letters.

The 26 are 20 strings in six letters (ar, be, fa, ja, ru, tr), five CV lines (three German, two Japanese) and the Increment Loop entry of the
German Android and Mobile pages. A script compared each one with the engine answers: 22 stand in an answer as a whole (HTML entities,
direction marks and one Arabic vowel sign aside). For the other four, every inserted word comes from one answer, and the rest of the sentence
is the text already published.

Every text that v2.1.6 changes has a PASS from both reviewers. Three CV lines (Svord Industries and TN-TECH in German, TN-TECH in Japanese)
were first left out of the review and were reviewed afterwards: `cv-lines.jsonl`.

## Open findings

1. **The live German, Korean and Kazakh letters still have a FAIL** (11.4.256(d)). v2.1.6 does not change them, so it neither adds nor fixes
   these errors. Tracked in VSC-566.
   - With the engine strings alone, reviewer B failed German and Korean again (A passed them): a capital `Ich` after the comma of
     the salutation, and the Korean particles `C++이`, `Retrofit와` and `Kotlin Multiplatform가`. Only hand edits fix those so far.
   - The six changed letters also keep errors. Reviewer B lists 29 minor issues in them; some corrections are among the 40, the
     other issues are only in the JSON files.
2. **The engine route is a deviation** (VSC-564). 11.4.255 names groq `llama-3.3-70b-versatile` and mistral `mistral-large-latest`. Both answered
   with errors, so HelixTranslate ran with a Cohere model (`_tools/helixtranslate-local.sh`). No other engine was used.
3. **No native speaker has reviewed any of these texts** (VSC-510). Both reviewers are AI models.
4. **The engine did not get the exact English of the site.** Each sentence was reworded to remove the ambiguity behind the error, for example
   "software package management ecosystems" for "package ecosystems". In rounds 2 and 3 product names were masked for most languages.
   An agent chose which answers to use. `engine-output.jsonl` has every text sent and every answer; its field `passed_script_check` says
   whether the answer had the wording that the agent expected.

| Provider and model (tracker item VSC-564) | Result on 2026-12-28 |
|---|---|
| groq `llama-3.3-70b-versatile` (canonical) | 404, model not available |
| mistral `mistral-large-latest` (canonical fallback) | 403, not in the subscription; smaller models answered 429 (seen, no log kept) |
| deepseek `deepseek-chat` | 401, the configured key is invalid |
| cohere `command-a-03-2025` | works. Usable for de, tr, ja and mostly ru; wrong words and broken grammar in kk and be; mixed in fa, ko, ar |

## Verdicts

- **A**: `review_translation.py` of the constitution, provider groq, model `openai/gpt-oss-120b`.
- **B**: one Claude Opus 5.6 agent per language, each in a directory that held only the English and its own language.

A text is PASS only when both say PASS. A cell of B is verdict, accuracy/fluency/completeness, then major + minor issues.

| Lang | Letter A | Letter B | Loop A | Loop B | shipped | held: engine | held: hand edit |
|---|---|---|---|---|---|---|---|
| de | as in v2.1.5 | as in v2.1.5: **FAIL** | PASS (3 of 3 runs) | PASS 5/4/5, 0 + 3 | 4 | 3 | 4 |
| fa | PASS | PASS 4/4/5, 0 + 5 | unchanged | unchanged | 3 | 0 | 2 |
| kk | as in v2.1.5 | as in v2.1.5: **FAIL** | unchanged | unchanged | 0 | 0 | 15 |
| ko | as in v2.1.5 | as in v2.1.5: **FAIL** | unchanged | unchanged | 0 | 5 | 4 |
| tr | PASS | PASS 4/4/5, 0 + 3 | unchanged | unchanged | 6 | 0 | 1 |
| ar | PASS | PASS 4/4/5, 0 + 7 | unchanged | unchanged | 2 | 0 | 5 |
| be | PASS | PASS 4/4/5, 0 + 4 | unchanged | unchanged | 3 | 0 | 4 |
| ru | PASS | PASS 5/4/5, 0 + 6 | unchanged | unchanged | 4 | 0 | 3 |
| ja | PASS | PASS 4/4/5, 0 + 4 | PASS | PASS 5/4/5, 0 + 2 | 4 | 0 | 2 |

One JSON file per language holds the verdicts, the open issues, and the shipped strings.
`held-back.jsonl` has the 48 held-back strings and both verdicts on the withheld German and Korean letters. The version with all 74
corrections had a PASS from both reviewers in every language; those verdicts are in commit `a7679e4d` of this branch.

### The reviewers are not stable

**B on the Persian letter.** B failed it in v2.1.5 and three corrections needed to pass. Two ship, among them the only major error ("closed
ecosystems"). The third, a translation of the title "Staff Software Engineer", is a hand edit and is held back. The first new run passed the
letter without mentioning the title, so two more runs were made: both PASS and rate the title as minor (`reviewer-b-runs.jsonl`).

A gave different verdicts for the same text in some runs. `reviewer-a-runs.jsonl` holds the repeated runs. Each letter that ships had one
run of A. Runs on the versions with hand edits are only in commit `a7679e4d`. One of five runs on the Arabic letter with all
corrections failed it for the English title in brackets, which also ships; the other four passed.

| Text | Runs of A |
|---|---|
| German Increment Loop, first version | 3 FAIL, 1 PASS: "Software Engineer" left in English; the engine's `Softwareentwickler` is used since, then 3 of 3 PASS |
| German Increment Loop as published in v2.1.5 | 1 FAIL, 2 PASS |
| Arabic letter as published in v2.1.5 | 1 FAIL, 2 PASS; the FAIL claims a wrong company name that is not in the text |

## Also still open after v2.1.6

- **Korean `계약직`** usually means a fixed-term employee, the same problem as `befristet` and `契約社員`. It is in the letter and in three CV jobs
  and needs a native speaker (VSC-510).
- **German `(Vertrag)`** for Svord Industries and TN-TECH on the expertise pages: literal, but not wrong.
- **es, fr, hi, sr, zh** passed the first review and were not changed. All five have a bare "M.Sc."; es, fr and sr also have
  "Staff Software Engineer" without a translation, and sr a doubtful salutation.

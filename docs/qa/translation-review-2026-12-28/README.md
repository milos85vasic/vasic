# Translation review record: cover letters and Increment Loop texts (2026-12-28)

| | |
|---|---|
| **Document** | `docs/qa/translation-review-2026-12-28/README.md` |
| **Revision** | 1 |
| **Items** | VSC-531, VSC-510 (roadmap VSC-436) |
| **Reviewed** | milosvasic.ru tag `v2.1.5` (`906a26c6fe3a`), `/cover-letter/<lang>/` and the Increment Loop entry on the Android and Mobile pages; the Increment Loop CV line in `_content_<lang>/docs/cv.md` |
| **Canon** | 11.4.256 (d): a stored verdict with scores and issues per language |

One JSON file per language holds both verdicts, every issue with an exact correction, and the sha256 of what was read.

## Reviewers

- **A**: the canonical `review_translation.py`, provider groq, model `openai/gpt-oss-120b`. It wrote none of the texts. The default models of
  groq, mistral, openrouter and zhipu answered with an error that day. A German copy with three planted errors got FAIL from it.
- **B**: one Claude Opus 5.6 agent per language, which saw only the English and the translated text. The translator was DeepSeek, but Claude
  agents corrected the letters and wrote the Increment Loop texts, so B alone would not be a different model for them.
- **Neither is a native speaker.** Native review stays owed in VSC-510.

A text is FAIL when either reviewer says FAIL. A cell of B is verdict, accuracy/fluency/completeness, then major + minor issues.

| Lang | Letter A | Letter B | Issues | Letter | Loop A | Loop B | Issues | Loop |
|---|---|---|---|---|---|---|---|---|
| ar | PASS | PASS 4/4/5 | 0 + 7 | **PASS** | PASS | PASS 5/4/5 | 0 + 2 | **PASS** |
| be | PASS | PASS 4/4/5 | 0 + 6 | **PASS** | PASS | PASS 5/4/5 | 0 + 1 | **PASS** |
| de | PASS | FAIL 5/4/5 | 1 + 5 | **FAIL** | PASS | FAIL 3/4/5 | 1 + 4 | **FAIL** |
| es | PASS | PASS 4/4/5 | 0 + 8 | **PASS** | PASS | PASS 5/4/5 | 0 + 5 | **PASS** |
| fa | PASS | FAIL 4/4/5 | 1 + 6 | **FAIL** | PASS | PASS 5/4/5 | 0 + 2 | **PASS** |
| fr | PASS | PASS 4/4/5 | 0 + 7 | **PASS** | PASS | PASS 5/4/5 | 0 + 2 | **PASS** |
| hi | PASS | PASS 4/4/5 | 0 + 6 | **PASS** | PASS | PASS 5/4/5 | 0 + 2 | **PASS** |
| ja | PASS | PASS 4/4/5 | 0 + 6 | **PASS** | PASS | PASS 4/5/5 | 0 + 1 | **PASS** |
| kk | PASS | FAIL 4/3/5 | 1 + 13 | **FAIL** | PASS | PASS 5/4/5 | 0 + 1 | **PASS** |
| ko | PASS | FAIL 4/3/5 | 3 + 6 | **FAIL** | PASS | PASS 5/4/5 | 0 + 2 | **PASS** |
| ru | PASS | PASS 4/4/5 | 0 + 13 | **PASS** | PASS | PASS 5/5/5 | 0 + 0 | **PASS** |
| sr | PASS | PASS 4/4/5 | 0 + 11 | **PASS** | PASS | PASS 5/4/5 | 0 + 1 | **PASS** |
| tr | PASS | FAIL 4/4/5 | 0 + 7 | **FAIL** | PASS | PASS 5/4/5 | 0 + 1 | **PASS** |
| zh | PASS | PASS 4/4/5 | 0 + 7 | **PASS** | PASS | PASS 4/4/5 | 0 + 2 | **PASS** |

## Needed to pass

| Text | Published | Correction |
|---|---|---|
| de letter | `Ich bewerbe mich auf eine Stelle` | `ich bewerbe mich auf eine Stelle` (lower case after the comma of the salutation) |
| de CV line | `befristet, Teilzeit` | `auf Vertragsbasis, Teilzeit` ("befristet" means fixed-term, which the source does not say) |
| fa letter | `چهار اکوسیستم بسته` | `چهار اکوسیستم مدیریت بسته‌های نرم‌افزاری` (reads as "four closed ecosystems") |
| fa letter | `در Harness من Staff Software Engineer و توسعه‌دهنده اصلی` | `در Harness من مهندس ارشد نرم‌افزار (Staff Software Engineer) و توسعه‌دهنده اصلی` |
| fa letter | `مدرک M.Sc.‎ در فناوری‌های اطلاعاتی معاصر` | `مدرک کارشناسی ارشد در فناوری‌های اطلاعاتی معاصر` |
| kk letter | `Bosch-де мен` | `Bosch-та мен`; fluency is 3, so its minor issues count too (see `kk.json`) |
| ko letter | `C++이 저의`, `Retrofit와 OkHttp`, `Kotlin Multiplatform가 포함됩니다` | `C++가 저의`, `Retrofit과 OkHttp`, `Kotlin Multiplatform이 포함됩니다`; fluency is 3, see `ko.json` |
| tr letter | `Lead Android Geliştiricisi` | `Baş Android Geliştiricisi` |
| tr letter | `Staff Software Engineer ve Feature Flag SDK ailesinin baş geliştiricisiydim` | `Kıdemli Uzman Yazılım Mühendisi (Staff Software Engineer) ve Feature Flag SDK ailesinin baş geliştiricisiydim` |

## Limits

- The two reviewers disagree on every FAIL: A passed all 28 texts. A caught planted fact errors, but it reported none of the grammar errors above.
- The B agents did not judge the English title "Staff Software Engineer" alike: fa and tr count it as an untranslated leftover, ar as a minor issue.
- The CV line was read in its source file, not in the CV PDFs. For German, `pdftotext` shows the wrong word in the published PDF too, and also at
  Svord Industries and TN-TECH, which were outside this review; a fix should cover all three.
- Nothing on the live site was changed. The corrections need a new site release and operator approval; 11.4.256(e) wants them made through the
  translation pipeline and reviewed again.

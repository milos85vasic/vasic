# VSC-475 — fa "Lead developer" must not read as Senior (2026-12-21)

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-21 |
| Item | VSC-475 (Task), stays In progress |
| Base | origin/main 0c7909c2 |

## RED before the change
After the Staff change (`مهندس نرم‌افزار Staff`), the Harness summary still rendered English "Lead developer"
as `توسعه‌دهندهٔ ارشد`, the word used for Senior, so the Harness entry read as a seniority contradiction.
Red command: `grep -n 'توسعه‌دهندهٔ ارشد' _content/career/locales/fa.yaml _content_fa/docs/cv.md`
→ fa.yaml:138, 156, 157 and cv.md:80, 88 (156 = Tehnicom role title "Senior Developer", correct).

## Change
Lead = `سرپرست فنی`, following the file's existing Lead = `سرپرست` convention (`سرپرست توسعهٔ اندروید`,
`سرپرست تیم اندروید`). `ارشد` is kept for Senior only. The noun phrase keeps the ezafe on the following noun
unchanged (`سرپرست فنی خانوادهٔ SDKهای …`), no new ZWNJ is needed.

Before / after:

| Site | Before | After |
|---|---|---|
| fa.yaml:138 | `توسعه‌دهندهٔ ارشد خانوادهٔ SDKهای بخش Feature Flag شرکت` | `سرپرست فنی خانوادهٔ SDKهای بخش Feature Flag شرکت` |
| fa.yaml:157 | `توسعه‌دهندهٔ ارشد پروژه‌های کلیدی مشتریان در صربستان و بریتانیا` | `سرپرست فنی پروژه‌های کلیدی مشتریان در صربستان و بریتانیا` |
| cv.md:80 | `توسعه‌دهندهٔ ارشد خانوادهٔ Feature Flag SDK برای تمام …` | `سرپرست فنی خانوادهٔ Feature Flag SDK برای تمام …` |
| cv.md:88 | `توسعه‌دهندهٔ ارشد پروژه‌های کلیدی مشتریان …` | `سرپرست فنی پروژه‌های کلیدی مشتریان …` |

Unchanged on purpose: fa.yaml:156 and the cv.md:88 bold role title `توسعه‌دهندهٔ ارشد، اندروید و وب` (Senior Developer).

## Not done here
Independent per-language review (11.4.256) and fa CV PDF regeneration (milosvasic.ru) are a separate PR, so
VSC-475 is NOT closed. Whether the fa Portfolio PDF contains the changed text is checked in that PR.

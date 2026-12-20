# VSC-476 RTL page-counter footer

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-20 |
| Item | VSC-476 (Task) |

## Cause (measured)

The CV PDF footer is `counter(page) " / " counter(pages)`. In an RTL document (ar, fa) the neutral ` / ` makes the
bidi algorithm lay the run out right to left, so page 4 of 5 prints `5 / 4`. The page count is real: both PDFs have 5
pages. It is a display defect, not a numbering defect.

## RED (unfixed generator, `bash _tools/pdf/build-pdfs.sh fa`, `pdftotext -f N -l N`)

```
Milos_Vasic_CV_FA.pdf pages=5
p2: 5/2   p3: 5/3   p4: 5/4   p5: 5/5
```

## Fix

One shared definition, `PAGE_COUNTER_CONTENT` in `_tools/pdf/build-pdfs.sh`, wraps the run in U+2066 (LRI) .. U+2069 (PDI):
`content: "\2066" counter(page) " / " counter(pages) "\2069";`. The same wrap is applied in
`_tools/career/render/html.py` (its own stylesheet).

## GREEN (fixed generator)

```
CV_FA pages=5   p2: 2/5  p3: 3/5  p4: 4/5  p5: 5/5
CV_AR pages=5   p2: 2/5  p3: 3/5  p4: 4/5  p5: 5/5
CV_EN pages=5   p2: 2/5  p3: 3/5  p4: 4/5  p5: 5/5
```

A rendered image of page 4 of the fa CV shows `4 / 5` at the bottom right.

## Regression gate (paired mutation)

`bash _tools/pdf/build-pdfs.sh --prove-page-counter` (needs weasyprint and pdftotext only). Exit 0 holds, 1 defect,
2 could not determine. Control M1 renders the old unisolated content in an RTL fixture and must print `5/4`, otherwise
the gate returns 2. Against the real content it asserts rtl pages 1, 4, 5 and ltr pages 2, 4, and that `html.py`
carries the isolate wrap. Mutation run with `PAGE_COUNTER_CONTENT` reverted to the old content: exit 1, rtl page 4
`5/4`, rtl page 1 `5/1`.

Regenerated PDFs are published by the separate milosvasic.ru change, not by this PR.

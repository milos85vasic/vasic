# VSC-472 — tracked CV PDF build + validation step (2026-12-21)

| Field | Value |
|---|---|
| Revision | 1 |
| Date | 2026-12-21 |
| Item | VSC-472 (roadmap VSC-436) |
| Base | main 46de0d86af76 |
| Driver | `scripts/build-cv-pdfs.sh` (registered as `build-cv-pdfs`) |
| Validator fix | `_tests/export/validate-pdf.js` rejects unknown flags |
| Site impact | none: PDFs written only under `--out`; nothing deployed |

## Reproduced RED (before any change)

The lost `scripts/pdfs.sh` is not in the tree (`ls scripts/pdfs.sh scripts/build-cv-pdfs.sh` -> both "No such file").
Built the real EN CV with the tracked builder into scratch, then drove the validator the way the lost script did:

```
--- wrong flags (--input/--output)
usage: node validate-pdf.js --pdf <file> --out <dir> --name <name> [...]       rc=2
--- typo flag --expects with a phrase NOT in the PDF
[export-validator] checks: 4 PASS / 0 FAIL / 0 SKIP of 4
[export-validator] verdict=PASS                                                 rc=0
```

## Root cause (§11.4.102)

`parseArgs` in the validator had no `else` branch: any flag it did not know was silently dropped. A caller that
misspelled or invented a flag (`--expects`, which asks for a required phrase) got a PASS for a check that never ran.
That is why the old step "did not do what it claimed". The second half of the item is that the build step existed
only in an untracked directory.

## Fix

* `validate-pdf.js`: an unknown argument now prints the accepted list and exits 2 (could not run as asked).
* `scripts/build-cv-pdfs.sh`: tracked driver. Builds the CV (via `_tools/pdf/build-pdfs.sh`, scratch output only) for
  `en` plus every `_content_<lang>/docs/cv.md` language and validates each `Milos_Vasic_CV_<LANG>.pdf` with
  `--pdf --out --name --min-words --min-ocr-words --min-images`. Exit 0 all PASS, 1 a PDF missing or validator FAIL,
  2 could not run. `--out` inside `milosvasic.ru/` or `vasic.digital/` is refused. Build output of the other two
  documents per language is produced by the builder and ignored.

Procedure: `bash scripts/build-cv-pdfs.sh --out <scratch-dir> [--langs "en de"]`, or validate existing PDFs with
`--validate-dir <dir>`. Publishing a regenerated PDF stays a separate approved deploy step.

## GREEN

```
$ bash scripts/build-cv-pdfs.sh --validate-dir <scratch>/pdf --langs en        # EN CV built by build-pdfs.sh
[cv-pdfs] en: validator rc=0 (verdict=PASS)                                     rc=0
$ node _tests/export/validate-pdf.js ... --expects x
validate-pdf: unknown argument "--expects" (accepted: ...)                      rc=2
```

## Paired mutation proof (`bash scripts/build-cv-pdfs.sh --prove-failure`, rc 0)

```
PASS C0 control: good PDF validates (rc=0)
PASS M1 broken PDF (raw markup leak, no images) must fail (rc=1)
PASS M2 missing CV PDF must fail (rc=1)
PASS M3 truncated PDF rejected (rc=2)
PASS M4 unknown validator flag rejected (rc=2)
prove-failure: all mutations caught, control green
```

Also on the real EN CV truncated to 20000 bytes: driver rc=2, never 0.

## Honest boundary

Only the languages listed in the PR description were built and validated in this change; the driver covers all 15
by default. `verify-check-registry.sh` shows 3 FACT DRIFT rows (`_tools/pdf/build-pdfs.sh`,
`_tools/helixtranslate-local.sh`, `_tools/translate/translate-content.sh`) that are present on an untouched main
checkout of these files (this change edits none of them).

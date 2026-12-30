# VSC-472 — tracked CV PDF build + validation step (2026-12-21)

| Field | Value |
|---|---|
| Revision | 2 |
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

## Review round 1 (NO-GO) — three more defects, reproduced RED then fixed

1. **Symlink bypass (blocking).** The guard compared logical paths. With a symlink to `milosvasic.ru`, `--out <link>/downloads --langs en`
   passed the refusal, built, and wrote into the tracked `milosvasic.ru/downloads/` (reproduced here: rc 0, `build-en.log` appeared there).
   Fix: `--out` and `--validate-dir` are resolved physically (`cd -P`, longest existing prefix, `..` in a missing remainder refused) and
   must be OUTSIDE the repository checkout (the stricter rule; the documented usage already uses a scratch dir outside the repo).
2. **Check before write.** `mkdir -p` ran before the refusal (`--out vasic.digital/x` returned rc 2 yet created the directory). Now refuse first.
3. **Hang on a missing option value.** `--out` as the last argument looped forever (`shift 2` fails with one argument left; reproduced as
   rc 124 under `timeout 10`). Now every value option needs a non-empty value, else rc 2.

After the fix, `milosvasic.ru`, `milosvasic.ru/`, `./milosvasic.ru/downloads`, `../vasic/milosvasic.ru/x`, `vasic.digital/x`, a symlink to the
site and a path under that symlink are all refused with rc 2, `vasic.digital/x` is not created, and `--out` with no value is rc 2.

New `--prove-failure` arms (each guard has a paired mutation switch, `CVPDFS_DISABLE=physical|checkfirst|argcount`, run against a fixture
root so nothing live is touched; every arm runs under `timeout`): G1/G2 symlink and symlink-under-parent refused (mutation `physical` stops
refusing), G2b/G2c repo-root symlink and `..` refused, G3/G3c in-repo refused and outside accepted, G4 refused without creating the
directory (mutation `checkfirst` leaves a directory), A1 missing and empty value for each option rc 2 (mutation `argcount` hangs, rc 124).

## Honest boundary

ONLY the English CV was built end to end (`build-pdfs.sh en` then the validator, PASS). The other languages are covered by the same
driver but were NOT built or validated in this change. `verify-check-registry.sh` shows 3 FACT DRIFT rows (`_tools/pdf/build-pdfs.sh`,
`_tools/helixtranslate-local.sh`, `_tools/translate/translate-content.sh`) on files this change does not edit.

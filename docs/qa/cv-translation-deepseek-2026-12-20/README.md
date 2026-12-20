# CV translation fr/fa/sr/kk/be via DeepSeek (2026-12-20)
Engine: HelixTranslate (helixtranslate-local.sh) with `-provider deepseek`; models deepseek-flash (default) and deepseek-v4-pro (only after Flash attempts failed). Built-in review: groq qwen/qwen3.8-27b (NOT the independent §11.4.256 review; that is dispatched separately).
`*.translated.md` = final selected pipeline output (sr: after cyrillize_sr.py). Review JSONs = built-in reviewer verdicts per selected attempt. Several files were ACCEPTED-SOFT (built-in reviewer FAIL on style only, accuracy>=4, completeness>=4, terms preserved) and need independent review; see summary*.txt.
Known: be career-strings reviewer flagged script_ok=False (Latin proper nouns/tech terms only) and a typo 'касдымізацыя'; kk/be/fa/sr items need native-quality independent review.

## Round 2 (2026-12-20, after independent §11.4.256 review of 32630eb2)
- `cyrillize_sr.py` gained a protected-token list (proper nouns, tech tokens) and a bare-domain protector; sr re-run from the Flash Latin output (not hand-patched), then a small recorded hand-fix (`handfix-2026-12-20/sr_handfix.py.txt`).
- fr/be/fa/kk: minimal hand-edits per reviewer findings, recorded as replace scripts in `handfix-2026-12-20/`. `unify.py` aligns cv.md experience role/location strings with the locale yaml.
- `fix_common.py`: all 14 `_content_*/docs/cv.md`: stale "15 years" -> 16 and stray one-word lines left by chunk boundaries removed.
- Truncated HelixTrack bullet completed in kk and be. `*.translated.md` hold the re-pipeline output; they pre-date the hand edits (the shipped cv.md/yaml are authoritative).

## Round 3 (delta-review follow-ups)
sr llama.cpp tags and em-dash spacing; ja Red Elf list item (ASCII dash, Latin name); kk "жүйелік образ" and "сақтау кезіндегі шифрлау"; fa ezafe on "توسعه‌دهندهٔ ارشد اندروید". PDFs for sr/kk/fa/ja rebuilt and validated (rc 0, PASS); yaml/cv.md role+location agreement re-checked (no mismatch in fr/sr/be/fa/kk).

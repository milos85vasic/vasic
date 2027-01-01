#!/usr/bin/env python3
"""Regression tests for the 2026-12-31 live audit of milosvasic.ru (VSC-436).

P4  the hub stat line says the profile claim ("15+"), in all 15 languages
P3  one digit system per language (Latin everywhere; see ``normalise_digits``)
P2  localized area pages carry no English closing line / area angle

Run:  python3 -m unittest discover -s _tools/career -p 'test_expertise_audit_fixes.py'
Generates in memory (``expertise_pages.generate()``); needs the site checkout at
``milosvasic.ru/`` for ``expertise_localized.json``.
"""
from __future__ import annotations

import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from career import expertise_pages as ep, model  # noqa: E402
from career.catalog import LOCALES  # noqa: E402

OVERLAYS = [l for l in LOCALES if l != "en"]
NON_LATIN_DIGITS = re.compile("[\u0660-\u0669\u06f0-\u06f9]")
_FILES: dict[str, str] = {}


def setUpModule() -> None:
    if not (ep.SITE / "expertise_localized.json").is_file():
        raise unittest.SkipTest("site checkout (milosvasic.ru/) not present")
    _FILES.update({k: v for k, v in ep.generate().items() if isinstance(v, str)})


def _stat(html: str) -> str:
    m = re.search(r'<p class="mv-expertise-stat">(.*?)</p>', html, re.S)
    assert m, "no mv-expertise-stat paragraph"
    return m.group(1)


class YearsClaim(unittest.TestCase):
    def test_hub_stat_says_15_plus_in_every_language(self):
        bad = []
        for lang in LOCALES:
            rel = "expertise/index.html" if lang == "en" else f"expertise/{lang}/index.html"
            if "15+" not in _stat(_FILES[rel]):
                bad.append((lang, _stat(_FILES[rel])))
        self.assertEqual(bad, [])

    def test_claim_comes_from_the_profile_metric(self):
        self.assertEqual(ep.years_claim(model.load_model().profile.raw), "15+")


class DigitSystem(unittest.TestCase):
    def test_normalise_digits(self):
        self.assertEqual(ep.normalise_digits("۱۵ سال · ٢٠٢٦"), "15 سال · 2026")
        self.assertEqual(ep.normalise_digits("15+ years, HTTP/3"), "15+ years, HTTP/3")

    def test_no_non_latin_digits_on_any_expertise_page(self):
        bad = sorted(rel for rel, html in _FILES.items()
                     if rel.endswith(".html") and NON_LATIN_DIGITS.search(html))
        self.assertEqual(bad, [])


class LocalizedClosing(unittest.TestCase):
    def test_every_locale_translates_the_closing_template(self):
        import yaml
        root = Path(__file__).resolve().parents[2] / "_content" / "career"
        en = next(t["text"] for t in yaml.safe_load((root / "profile.yaml").read_text(encoding="utf-8"))["templates"]
                  if t["i18n"] == "tmpl.cl.emphasis")
        en = " ".join(en.split())
        for lang in OVERLAYS:
            bundle = yaml.safe_load((root / "locales" / f"{lang}.yaml").read_text(encoding="utf-8"))
            tr = " ".join(str(bundle["strings"].get("tmpl.cl.emphasis", "")).split())
            self.assertTrue(tr and tr != en and "{list}" in tr, f"{lang}: closing template untranslated")

    def test_no_english_closing_or_angle_on_localized_area_pages(self):
        m = model.load_model()
        angles = [a.cover_angle for a in m.areas]
        bad = []
        for rel, html in _FILES.items():
            parts = rel.split("/")
            if len(parts) == 4 and parts[0] == "expertise" and parts[2] in OVERLAYS:
                for needle in ["Across these projects", "discipline carries", *angles]:
                    if needle in html:
                        bad.append((rel, needle))
        self.assertEqual(bad, [])


if __name__ == "__main__":
    unittest.main()

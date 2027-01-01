#!/usr/bin/env python3
"""P3 digit convention: Persian (fa) and Arabic (ar) pages use Latin digits 0-9.

Live audit 2026-12-31: fa pages mixed Persian digits (۱۵) with Latin ones (15+) in one
page, and ar was Latin almost everywhere except four product pages. Decision (recorded
in the PR): ONE rule for both languages -- Latin digits -- because the pages are full of
technical tokens that are Latin by nature (HTTP/3, Go 1.22, 15+, 43 providers), and the
tiles, metrics, JSON-LD and the English source already are. The rule covers the text that
feeds the generated pages (the generator sources) and the rendered pages themselves.

Run:  python3 -m unittest discover -s _tools/career -p 'test_digit_convention.py'
Page checks need the pages generated (expertise_pages.py) and the gen output in the site.
"""
from __future__ import annotations

import re
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from career import expertise_pages as ep  # noqa: E402

ROOT = Path(__file__).resolve().parents[2]
SITE = ep.SITE
NON_LATIN = {"fa": re.compile(r"[\u06f0-\u06f9\u0660-\u0669]"),
             "ar": re.compile(r"[\u06f0-\u06f9\u0660-\u0669]")}
# Arabic decimal/thousands/percent signs only ever accompany non-Latin digits.
SEPARATORS = re.compile(r"(?<=\d)[\u066b\u066c\u066a]|[\u066b\u066c\u066a](?=\d)")
SCRIPT_STYLE = re.compile(r"<(script|style)\b.*?</\1>", re.S | re.I)


def offenders(text: str, lang: str) -> list[str]:
    return sorted(set(NON_LATIN[lang].findall(text) + SEPARATORS.findall(text)))


class Rule(unittest.TestCase):
    def test_detector_catches_both_scripts(self):  # the mutation: a detector that sees nothing
        self.assertTrue(offenders("\u06f1\u06f5+ سال", "fa"))
        self.assertTrue(offenders("\u0661\u0665 عاماً", "ar"))
        self.assertTrue(offenders("2\u066b0", "ar"))
        self.assertEqual(offenders("15+ سال HTTP/3 2.0 43%", "fa"), [])


class Sources(unittest.TestCase):
    """The files the generators read."""

    def _files(self, lang: str) -> list[Path]:
        out = sorted((ROOT / f"_content_{lang}" / "products").glob("*.md"))
        out += sorted((ROOT / f"_content_{lang}" / "sites").glob("*.md")) if lang == "fa" else []
        if lang == "fa":
            out += [ROOT / "_content/career/locales/fa.yaml",
                    ROOT / "_content/sites/milosvasic-ru.home.fa.json"]
        return out

    def test_sources_use_latin_digits(self):
        for lang in ("fa", "ar"):
            bad = {str(p.relative_to(ROOT)): offenders(p.read_text(encoding="utf-8"), lang)
                   for p in self._files(lang)}
            bad = {k: v for k, v in bad.items() if v}
            self.assertEqual(bad, {}, lang)


class Pages(unittest.TestCase):
    def _pages(self, lang: str) -> list[Path]:
        pats = [f"expertise/{lang}/index.html", f"expertise/*/{lang}/index.html",
                f"products/{lang}/*.html", f"{lang}/index.html", f"portfolio/{lang}/index.html",
                f"cover-letter/{lang}/index.html"]
        return sorted(p for pat in pats for p in SITE.glob(pat))

    def test_rendered_pages_use_latin_digits(self):
        for lang in ("fa", "ar"):
            pages = self._pages(lang)
            self.assertGreater(len(pages), 40, f"{lang}: pages not generated?")
            bad = {str(p.relative_to(SITE)): offenders(SCRIPT_STYLE.sub("", p.read_text(encoding="utf-8")), lang)
                   for p in pages}
            bad = {k: v for k, v in bad.items() if v}
            self.assertEqual(bad, {}, lang)

    def test_expertise_localized_json(self):
        import json
        for lang in ("fa", "ar"):
            blob = json.dumps(json.loads((SITE / "expertise_localized.json").read_text("utf-8"))[lang],
                              ensure_ascii=False)
            self.assertEqual(offenders(blob, lang), [], lang)


if __name__ == "__main__":
    unittest.main()

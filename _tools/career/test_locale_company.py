#!/usr/bin/env python3
"""A company label may be localized (``company_i18n``), with English fallback.

Run:  python3 -m unittest discover -s _tools/career -p 'test_locale_company.py'

Regression: the resolver copied ``company`` verbatim, so "Enreach (formerly
Summa)" stayed English in the experience heading and the timeline of every
localized expertise page while the published CVs localize it.
"""
from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from career import expertise_pages as ep, resolve as resolve_mod  # noqa: E402
from career.catalog import LOCALES, load_locale  # noqa: E402
from career.model import load_model  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
KEY = "exp.enreach.company"
MODEL = load_model()
EN = MODEL.profile.get("exp.enreach")["company"]


def _doc(lang, model=MODEL):
    return resolve_mod.resolve(model, "android", lang, root=REPO, epoch=0)


def _company(doc, job="exp.enreach"):
    return next(e["company"] for e in doc["experience"] if e["id"] == job)


class LocalizedCompany(unittest.TestCase):
    def test_label_equals_the_one_in_the_published_cv_source(self):
        """The page label must be the label of the same language's CV text."""
        for lang in LOCALES[1:]:
            label = load_locale(lang, REPO).strings.get(KEY, "")
            cv = (REPO / f"_content_{lang}" / "docs" / "cv.md").read_text(encoding="utf-8")
            self.assertTrue(label, lang)
            self.assertIn(f"— {label}**", cv, lang)

    def test_heading_and_timeline_use_the_localized_label(self):
        for lang in LOCALES[1:]:
            label = load_locale(lang, REPO).strings.get(KEY)
            doc = _doc(lang)
            self.assertEqual(_company(doc), label, lang)
            for html in (ep.render_experience(doc), ep.render_timeline(doc)):
                self.assertIn(label, html, lang)
                if lang != "es":  # the Spanish CV keeps the English label
                    self.assertNotIn(EN, html, lang)

    def test_english_page_keeps_the_master(self):
        self.assertEqual(_company(_doc("en")), EN)

    def test_company_without_a_localized_label_falls_back_to_english(self):
        self.assertEqual(_company(_doc("de"), "exp.bosch"), "Bosch")

    def test_missing_translation_falls_back_to_english(self):
        model = copy.deepcopy(MODEL)
        model.profile.get("exp.enreach")["company_i18n"] = "exp.enreach.no_such_key"
        self.assertEqual(_company(_doc("de", model)), EN)


if __name__ == "__main__":
    unittest.main()

#!/usr/bin/env python3
"""Follow-ups of the milosvasic.ru v2.1.1 reviews: brand names, recipes, wording.

Run:  python3 -m unittest discover -s _tools/career -p 'test_cv_followups.py'

Each case failed before its fix:

* ar, hi and ko transliterated Enreach and Summa, while other text said "Enreach".
* es translated the product name "Connected Vehicles SDK".
* The android-aosp, react-native and android pages missed a job that the
  English CV describes with that technology.
* The be and kk CVs said the Android apps were for "Serbian media and web
  projects"; the web projects are separate work.
"""
from __future__ import annotations

import copy
import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from career import expertise_pages as ep, resolve as resolve_mod  # noqa: E402
from career.catalog import LOCALES, load_locale  # noqa: E402
from career.model import load_model, validate  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
MODEL = load_model()


def _cv(lang: str) -> str:
    name = "_content" if lang == "en" else f"_content_{lang}"
    return (REPO / name / "docs" / "cv.md").read_text(encoding="utf-8")


def _cv_entry(lang: str, needle: str) -> str:
    """The one experience bullet of the CV whose bold heading holds ``needle``."""
    hits = [
        line for line in _cv(lang).splitlines()
        if line.startswith("- **") and needle in line.split("**")[1]
    ]
    assert len(hits) == 1, (lang, needle, len(hits))
    return hits[0]


class BrandNamesStayLatin(unittest.TestCase):
    def test_enreach_and_summa(self):
        for lang in LOCALES[1:]:
            strings = load_locale(lang, REPO).strings
            for key in ("exp.enreach.b1", "exp.enreach.summary", "exp.enreach.company"):
                self.assertIn("Enreach", strings[key], (lang, key))
            self.assertIn("Summa", strings["exp.enreach.company"], lang)
            self.assertIn("Summa", _cv_entry(lang, "Enreach"), lang)

    def test_no_transliteration_is_left(self):
        for lang, forms in {
            "ar": ("إنريتش", "سومّا"),
            "hi": ("एनरीच", "एनरिच", "(पूर्व में समा)"),
            "ko": ("엔리치", "서마"),
        }.items():
            text = _cv(lang) + "\n".join(load_locale(lang, REPO).strings.values())
            for form in forms:
                self.assertFalse(form in text, (lang, form))

    def test_hindi_keeps_the_android_toolkit_name(self):
        strings = load_locale("hi", REPO).strings
        text = _cv("hi") + "\n".join(strings.values())
        self.assertNotRegex(text, "एंड्रॉ[इय]ड-टूलकिट")
        self.assertIn("Android-Toolkit", strings["exp.redelf.b1"])

    def test_spanish_keeps_the_bosch_product_name(self):
        strings = load_locale("es", REPO).strings
        for text in (strings["exp.bosch.b1"], strings["exp.bosch.summary"], _cv_entry("es", "Bosch")):
            self.assertIn("Connected Vehicles SDK", text)
            self.assertNotIn("Vehículos Conectados", text)


class RecipesFollowTheEnglishCv(unittest.TestCase):
    #: area -> (company, technology the English CV entry names)
    CASES = {
        "android-aosp": ("Svord Industries", "AOSP"),
        "react-native": ("Gelato", "React Native"),
        "android": ("Red Elf", "Android"),
    }

    def test_every_generated_page_lists_the_job(self):
        pages = ep.generate()
        for area, (company, tech) in self.CASES.items():
            self.assertIn(tech, _cv_entry("en", company), area)
            for lang in LOCALES:
                sub = "" if lang == "en" else f"{lang}/"
                html = pages[f"expertise/{area}/{sub}index.html"]
                self.assertEqual(
                    html.count(f'mv-area-exp__company">{company}</h3>'), 1, (area, lang)
                )

    def test_page_only_job_stays_out_of_the_cv(self):
        """The Android CV PDF is at its page budget; Red Elf is on the page only."""
        for lang in LOCALES:
            doc = resolve_mod.resolve(MODEL, "android", lang, root=REPO, epoch=0)
            self.assertNotIn("exp.redelf", [e["id"] for e in doc["experience"]], lang)

    def test_unknown_page_only_job_is_a_model_error(self):
        model = copy.deepcopy(MODEL)
        model.area("android").page_experience.append("exp.no_such_job")
        errors = validate(model.profile, model.areas)
        self.assertTrue(any("page_experience" in e for e in errors), errors)

    def test_compact_layout_only_for_the_long_job_lists(self):
        """android and mobile need the compact CV layout to fit three pages; no other area gets it."""
        from career.render import html, latex
        self.assertEqual({a.id for a in MODEL.areas if a.compact}, {"android", "mobile"})
        for area, want in (("android", True), ("mobile", True), ("go", False)):
            doc = resolve_mod.resolve(MODEL, area, "en", root=REPO, epoch=0)
            self.assertEqual(latex._COMPACT in latex._preamble(doc, cover=False), want, area)
            self.assertNotIn(latex._COMPACT, latex._preamble(doc, cover=True))
            fa = resolve_mod.resolve(MODEL, area, "fa", root=REPO, epoch=0)
            self.assertEqual(html._COMPACT_CSS in html.render_document(fa), want, area)


class TehnicomWebProjectsAreSeparate(unittest.TestCase):
    def test_cv_entry(self):
        for lang, good, bad in (
            ("be", "а таксама вэб-праекты", "медыяпраектаў"),
            ("kk", "сондай-ақ веб-жобалар", "веб-жобаларына"),
        ):
            entry = _cv_entry(lang, "Tehnicom Solutions")
            self.assertIn(good, entry, lang)
            self.assertNotIn(bad, entry, lang)


if __name__ == "__main__":
    unittest.main()

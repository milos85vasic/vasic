#!/usr/bin/env python3
"""The two unlinked CV PDFs: the checker, and the build step that keeps them current.

Run:  python3 -m unittest discover -s _tools/career -p 'test_unlinked_cv_pdfs.py'

RED on 2026-12-27: check_unlinked_cv_pdfs.py --base-url https://milosvasic.ru
exited 1 for both files, which still carried the January 2025 chronology.
"""
from __future__ import annotations

import contextlib
import io
import os
import shutil
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

import check_unlinked_cv_pdfs as chk  # noqa: E402

CV = (chk.REPO / "_content/docs/cv.md").read_text(encoding="utf-8")
FACTS = chk.required_facts(CV)
# The Work experience lines of the January 2025 PDFs, as pdftotext prints them.
OLD_TEXT = """
Harness - Belgrade, Serbia (full-time), from 03/2020 until 12/2024, Staff Software Engineer (various
technologies)
Leica Geosystems - Heerbrugg, Switzerland (full-time), from 02/2016 until 02/2020, Android and iOS
Bosch - Belgrade, Serbia (full-time), from 01/2010 until 01/2016, Android SDK Developer
TN-TECH - Novi Sad, Serbia (part-time), from 03/2017
Increment Loop - Belgrade, Serbia (part-time), from 09/2023
"""
CAN_BUILD = all(map(shutil.which, ("pandoc", "weasyprint", "pdftoppm", "pdftotext")))


class Text(unittest.TestCase):
    def test_every_dated_employer_is_required(self):
        self.assertEqual(len(FACTS), 11)
        self.assertIn(("Bosch", "04/2016 - 01/2018"), FACTS)
        self.assertIn(("Svord Industries", "2025 - Present"), FACTS)

    def test_old_text_fails_and_current_text_passes(self):
        bad = chk.text_violations(OLD_TEXT, FACTS)
        self.assertEqual(sum(v.startswith("obsolete") for v in bad), len(chk.OBSOLETE))
        self.assertEqual(sum(v.startswith("missing") for v in bad), len(FACTS))
        self.assertEqual(chk.text_violations(CV, FACTS), [])

    def test_one_wrong_date_is_caught(self):
        changed = CV.replace("04/2016 – 01/2018", "04/2016 – 01/2019")
        self.assertNotEqual(changed, CV)
        self.assertEqual(chk.text_violations(changed, FACTS), ["missing: Bosch · 04/2016 - 01/2018"])

    def test_unparseable_source_is_undetermined(self):
        with self.assertRaises(chk.Undetermined):
            chk.required_facts("## Experience\n\nnothing\n")


@unittest.skipUnless(CAN_BUILD, "pandoc, weasyprint and poppler are needed")
class Build(unittest.TestCase):
    """The real build script, writing to a scratch site."""

    @classmethod
    def setUpClass(cls):
        tmp = tempfile.TemporaryDirectory()
        cls.addClassCleanup(tmp.cleanup)
        cls.site = Path(tmp.name)
        cls.copied = cls.build(cls.site, UNLINKED_CV_DIR_OVERRIDE=str(cls.site / "assets/pdf"))

    @staticmethod
    def build(site: Path, lang: str = "en", **env: str) -> str:
        clean = {k: v for k, v in os.environ.items() if k != "UNLINKED_CV_DIR_OVERRIDE"}
        return subprocess.run(
            ["bash", str(chk.REPO / "_tools/pdf/build-pdfs.sh"), lang],
            env={**clean, "OUT_DIR_OVERRIDE": str(site / "downloads"),
                 "VASIC_OUT_DIR_OVERRIDE": str(site / "company"), **env},
            check=True, capture_output=True, text=True,
        ).stdout

    def run_check(self) -> tuple[int, str]:
        out = io.StringIO()
        with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
            rc = chk.main(["--site-dir", str(self.site)])
        return rc, out.getvalue()

    def test_english_build_refreshes_both_files(self):
        self.assertEqual(self.copied.count("(copy of Milos_Vasic_CV_EN.pdf)"), 2)
        rc, out = self.run_check()
        self.assertEqual(rc, 0, out)

    def test_scratch_build_and_other_languages_copy_nothing(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertNotIn("copy of", self.build(Path(tmp)))
            out = self.build(Path(tmp), "de", UNLINKED_CV_DIR_OVERRIDE=f"{tmp}/unlinked")
            self.assertNotIn("copy of", out)
            self.assertFalse(Path(tmp, "unlinked").exists())

    def test_damage_is_reported(self):
        full = self.site / chk.UNLINKED[1]
        good = full.read_bytes()
        self.addCleanup(full.write_bytes, good)
        for data, message in ((b"<html>", "not a PDF"), (good + b"\n", "differs from")):
            full.write_bytes(data)
            rc, out = self.run_check()
            self.assertEqual(rc, 1)
            self.assertIn(message, out)
        full.unlink()
        self.assertIn("not found", self.run_check()[1])

    def test_missing_current_cv_is_undetermined(self):
        with tempfile.TemporaryDirectory() as tmp, contextlib.redirect_stderr(io.StringIO()):
            self.assertEqual(chk.main(["--site-dir", tmp]), 2)


if __name__ == "__main__":
    unittest.main()

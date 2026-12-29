#!/usr/bin/env python3
"""The hand-written CVs state the same jobs, in the same order, with the same dates, as profile.yaml.

Run:  python3 -m unittest discover -s _tools/career -p 'test_cv_job_facts.py'

Defects this catches, all seen while v2.1.4 was prepared: a new job added to the skills section of one
translation, Harness (ended 07/2022) listed above Gelato (07/2022 - 07/2023), and an end date corrected in
the profile but not in a CV.
"""
from __future__ import annotations

import ast
import re
import sys
import unittest
from pathlib import Path

import yaml

REPO = Path(__file__).resolve().parents[2]
PROFILE = yaml.safe_load((REPO / "_content/career/profile.yaml").read_text(encoding="utf-8"))
JOBS = {e["id"].removeprefix("exp."): e for e in PROFILE["experience"]}

# Order in the prose CVs: newest first, with two long-running part-time roles placed by hand
# (TN-TECH after the 2020-2021 job, Red Elf last).
CV_ORDER = ["svord", "increment", "gelato", "harness", "enreach", "tntech", "leica", "bosch", "deploy",
            "youngculture", "tehnicom", "redelf"]
PLACED_BY_HAND = {"tntech", "redelf"}
CVS = {p.parent.parent.name.removeprefix("_content").lstrip("_") or "en": p
       for p in sorted(REPO.glob("_content*/docs/cv.md"))}

_PERSIAN = str.maketrans("۰۱۲۳۴۵۶۷۸۹", "0123456789")
_DATE = re.compile(r"(?P<m1>\d{2})/(?P<y1>\d{4})"
                   r"|(?P<y2>\d{4})(?:\s*[年년]\s*(?P<m2>\d{1,2})\s*[月월]|\.(?P<m3>\d{2}))?")


def dates(text: str) -> list[str]:
    """Dates of a "start - end" range as YYYY-MM (or YYYY), whatever the locale's notation."""
    out = []
    for m in _DATE.finditer(text.translate(_PERSIAN)):
        month = m["m1"] or m["m2"] or m["m3"]
        out.append((m["y1"] or m["y2"]) + (f"-{int(month):02d}" if month else ""))
    return out


def expected(job: str) -> list[str]:
    return [str(JOBS[job][k]) for k in ("start", "end") if JOBS[job].get(k)]


def cv_jobs(text: str) -> list[list[str]]:
    """Date ranges of the dated bullets in the experience section (the fifth of seven)."""
    sections = re.split(r"^## ", text, flags=re.M)[1:]
    assert len(sections) == 7, len(sections)
    bullets = [b for b in sections[4].splitlines() if b.startswith("- **")]
    # 34 characters after the "·" hold the longest range and stop before the description.
    return [dates(b.split("**", 2)[2].split("·", 1)[1][:34]) for b in bullets if "·" in b]


class CvJobFacts(unittest.TestCase):
    def test_order_covers_every_job_newest_first(self):
        self.assertEqual(set(CV_ORDER), set(JOBS))
        starts = [str(JOBS[j]["start"]) for j in CV_ORDER if j not in PLACED_BY_HAND]
        self.assertEqual(starts, sorted(starts, reverse=True))

    def test_every_cv_matches_the_profile(self):
        self.assertEqual(len(CVS), 15)
        want = [expected(j) for j in CV_ORDER]
        for lang, path in CVS.items():
            with self.subTest(lang=lang):
                self.assertEqual(cv_jobs(path.read_text(encoding="utf-8")), want)

    def test_standalone_cvs_match_the_profile(self):
        """The scripts name jobs by id, newest first; their dates are the profile's (cv_android/positions.py)."""
        sys.path.insert(0, str(REPO / "_tools/cv_android"))
        import positions
        for name in ("build.py", "build_ai.py"):
            tree = ast.parse((REPO / "_tools/cv_android" / name).read_text(encoding="utf-8"))
            entries = next(ast.literal_eval(n.value) for n in tree.body
                           if isinstance(n, ast.Assign) and n.targets[0].id == "POSITIONS")
            ids = [e[0].removeprefix("exp.") for e in entries if e[0]]
            with self.subTest(cv=name):
                self.assertGreaterEqual(len(ids), 10)
                self.assertEqual([CV_ORDER.index(i) for i in ids], sorted(CV_ORDER.index(i) for i in ids))
                rows = positions.experience(entries)
                self.assertEqual([dates(r[3]) for r in rows if r[3] != "Open source"], [expected(i) for i in ids])

    def test_positions_refuse_an_unknown_id(self):
        sys.path.insert(0, str(REPO / "_tools/cv_android"))
        import positions
        with self.assertRaises(KeyError):
            positions.experience([("exp.nobody", "")])


if __name__ == "__main__":
    unittest.main()

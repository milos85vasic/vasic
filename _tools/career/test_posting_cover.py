#!/usr/bin/env python3
"""``career cover``: a fixed per-language cover letter with company, role and send date substituted (JSK-T160).

Run:  python3 -m unittest discover -s _tools/career -p 'test_posting_cover.py'

Real renderer, real gates, real extraction and (when a job_seeker checkout is near) job_seeker's own
validator.  All company and role values are made up.  A missing toolchain SKIPS, never passes.
"""
from __future__ import annotations

import json
import os
import shutil
import subprocess
import sys
import tempfile
import unicodedata
import unittest
from datetime import datetime, timezone
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))

from career import buildlib, overlay as overlay_mod, sample_build  # noqa: E402
from career import test_manifest_contract as contract  # noqa: E402

CLI = Path(__file__).resolve().with_name("career.py")
REPO = CLI.parents[2]
AREA = sample_build.SAMPLE_AREA
DAY = "2026-12-17"
A, B = "Zylofab Widgets", "Quorvane Labs"
ROLE = "Senior Backend Engineer"


def text_of(pdf: Path) -> str:
    from career import gates
    r = subprocess.run(["pdftotext", "-layout", str(pdf), "-"], capture_output=True, text=True, timeout=60, check=True)
    return " ".join(unicodedata.normalize("NFKC", gates._strip_bidi_controls(r.stdout)).split())


class SlotRules(unittest.TestCase):
    """Pure rules, no toolchain: the same refusals job_seeker's SlotValues.Validate makes."""

    def test_unusable_values(self):
        from career import posting_cover as pc
        for bad in (("", "r", DAY), ("  ", "r", DAY), ("c", "[Role]", DAY), ("{{c}}", "r", DAY), ("c", "TBD", DAY),
                    ("c", "a\tb", DAY), ("x" * 201, "r", DAY), ("c", "r", "2026-1-1"), ("c", "r", "2026-02-30")):
            with self.subTest(bad=bad[2:], c=len(bad[0])), self.assertRaises(pc.CoverError):
                pc.validate_slots(*bad)
        self.assertEqual(pc.validate_slots("c", "r", DAY), int(datetime(2026, 12, 17, tzinfo=timezone.utc).timestamp()))

    def test_letter_check(self):
        from career import posting_cover as pc
        self.assertEqual(pc.check_letter(f"Re: {ROLE} - {A}", A, ROLE), [])
        self.assertTrue(pc.check_letter(f"{A} {A} {ROLE}", A, ROLE))     # twice
        self.assertTrue(pc.check_letter(f"{ROLE}", A, ROLE))             # absent
        self.assertTrue(pc.check_letter(f"{A} {ROLE} [Company]", A, ROLE))  # unfilled bracket token
        self.assertEqual(pc.check_letter("Re: Cloud Engineer - Go", "Go", "Cloud Engineer"), [])
        self.assertTrue(pc.check_letter("Google, Cloud Engineer", "Go", "Cloud Engineer"))  # "Go" is not "Google"


@unittest.skipUnless(sample_build.have_toolchain(), "lualatex or pdftotext missing: cannot determine")
class PostingCover(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.base_td, out, cls.priv = sample_build.scratch_pair()
        cls.base = cls.priv / "set"
        cls.base.mkdir()
        sample_build.build_sample(cls.base, cls.priv)

    @classmethod
    def tearDownClass(cls):
        cls.base_td.cleanup()

    def setUp(self):
        td = tempfile.TemporaryDirectory(prefix="cover-", dir=self.priv)
        self.addCleanup(td.cleanup)
        self.set = Path(td.name) / "set"
        shutil.copytree(self.base, self.set)

    def run_cover(self, lang="en", company=A, role=ROLE, date=DAY, out=None):
        env = {**os.environ, overlay_mod.ENV: str(self.priv)}
        return subprocess.run([sys.executable, str(CLI), "cover", "--set", str(out or self.set), "--area", AREA,
                               "--lang", lang, "--company", company, "--role", role, "--date", date],
                              env=env, capture_output=True, text=True, timeout=600)

    def manifest(self):
        return json.loads((self.set / "manifest.json").read_text(encoding="utf-8"))

    def snapshot(self):
        return {p.name: buildlib.sha256_file(p) for p in self.set.iterdir() if p.is_file() and not p.name.startswith(".")}

    def pdf(self, lang="en"):
        return self.set / f"cover-{AREA}-{lang}.pdf"

    def test_company_once_role_and_manifest(self):
        before = self.manifest()
        for lang in sample_build.SAMPLE_LANGS:  # LaTeX Latin, LaTeX Cyrillic, WeasyPrint RTL
            with self.subTest(lang=lang):
                r = self.run_cover(lang)
                self.assertEqual(r.returncode, 0, r.stderr[-1500:])
                t = text_of(self.pdf(lang))
                self.assertEqual(t.casefold().count(A.casefold()), 1)
                self.assertIn(ROLE, t)
                e = self.manifest()["files"][self.pdf(lang).name]
                self.assertEqual((e["company"], e["role"], e["cover_date"], e["gate"]), (A, ROLE, DAY, "pass"))
                self.assertEqual(e["sha256"], buildlib.sha256_file(self.pdf(lang)))
                self.assertEqual(e["bytes"], self.pdf(lang).stat().st_size)
        after = self.manifest()
        self.assertEqual((after["epoch"], after["overlay_sha"], after["count"]),
                         (before["epoch"], before["overlay_sha"], before["count"]))
        for name, e in after["files"].items():
            if not name.startswith("cover-"):
                self.assertEqual(e, before["files"][name], name)

    def test_printed_date_is_the_send_date(self):
        from career import resolve
        self.assertEqual(self.run_cover().returncode, 0)
        day = int(datetime(2026, 12, 17, tzinfo=timezone.utc).timestamp())
        self.assertIn(resolve._localized_date("en", day), text_of(self.pdf()))

    def test_swap_company_replaces_and_changes_hash(self):
        self.assertEqual(self.run_cover().returncode, 0)
        first = self.manifest()["files"][self.pdf().name]["sha256"]
        self.assertEqual(self.run_cover(company=B).returncode, 0)
        t = text_of(self.pdf()).casefold()
        self.assertNotIn(A.casefold(), t)
        self.assertEqual(t.count(B.casefold()), 1)
        self.assertNotEqual(first, self.manifest()["files"][self.pdf().name]["sha256"])

    def test_markup_characters_are_text(self):
        company = "Zq R&D_100% #1 {Co} $x"
        r = self.run_cover(company=company)
        self.assertEqual(r.returncode, 0, r.stderr[-1500:])
        self.assertEqual(text_of(self.pdf()).count(company), 1)

    def test_unusable_values_are_refused_and_nothing_changes(self):
        before = self.snapshot()
        bad = [{"company": ""}, {"company": "   "}, {"company": "[Company]"}, {"company": "{{company}}"},
               {"role": "TODO"}, {"role": "a\nb"}, {"company": "x" * 201}, {"date": "17.12.2026"},
               {"date": "2026-02-30"}, {"lang": "xx"}]
        for kw in bad:
            with self.subTest(kw=list(kw)):
                self.assertEqual(self.run_cover(**kw).returncode, 2)
                self.assertEqual(self.snapshot(), before)

    def test_company_already_in_the_letter_fails_the_gate_and_nothing_changes(self):
        before = self.snapshot()
        dirs = sorted(p.name for p in self.set.iterdir() if p.is_dir())
        r = self.run_cover(company="Engineer")  # also part of the role: present more than once
        self.assertEqual(r.returncode, 1, r.stderr[-800:])
        self.assertEqual(self.snapshot(), before)
        self.assertEqual(sorted(p.name for p in self.set.iterdir() if p.is_dir()), dirs)  # no temp directory left behind

    def test_foreign_or_missing_set_is_refused(self):
        m = self.manifest()
        m["overlay_sha"] = "0" * 64
        (self.set / "manifest.json").write_text(json.dumps(m), encoding="utf-8")
        before = self.snapshot()
        self.assertEqual(self.run_cover().returncode, 2)
        self.assertEqual(self.snapshot(), before)
        (self.set / "manifest.json").unlink()
        self.assertEqual(self.run_cover().returncode, 2)

    def test_build_directory_and_checkout_are_refused(self):
        for target in (REPO / ".cache-career", REPO / "_tools"):
            with self.subTest(target=target.name):
                r = self.run_cover(out=target)
                self.assertEqual(r.returncode, 2)
                self.assertIn("outside", r.stderr)

    @unittest.skipUnless(shutil.which("go") and contract.JS is not None, "go or job_seeker checkout missing")
    def test_real_validator_accepts_this_posting_only(self):
        for lang in sample_build.SAMPLE_LANGS:
            self.assertEqual(self.run_cover(lang).returncode, 0)
        sha = self.manifest()["overlay_sha"]
        now = datetime(2026, 12, 17, 12, tzinfo=timezone.utc)
        ok = contract.go_probe(self.set, sha, now, A, ROLE)
        self.assertEqual((ok["check"], ok["cover"]), ("ok", "ok"), ok)
        self.assertEqual(contract.go_probe(self.set, sha, now, B, ROLE)["cover"], "company")
        self.assertEqual(contract.go_probe(self.set, sha, now, A, "Other Role")["cover"], "role")
        self.assertEqual(contract.go_probe(self.set, sha, now.replace(day=18), A, ROLE)["cover"], "date_stale")


if __name__ == "__main__":
    unittest.main()

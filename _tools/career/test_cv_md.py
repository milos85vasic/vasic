"""cv_md.py: the generated position lines are today's text, and a change in the source reaches every CV."""
import contextlib
import io
import os
import re
import shutil
import subprocess
import sys
import tempfile
import unittest
from unittest import mock
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # -> _tools

from career import check_positions as cp, cv_md  # noqa: E402

#: Languages whose position lines are generated.
LANGS = sorted(path.stem for path in (cp.REPO / cv_md.DATA).glob("*.yaml"))


class CvMd(unittest.TestCase):
    def setUp(self):
        tmp = tempfile.TemporaryDirectory(prefix="cv-md-")
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        shutil.copytree(cp.REPO / "_content/career", self.root / "_content/career")
        for lang in LANGS:
            target = cp.cv_path(self.root, lang)
            target.parent.mkdir(parents=True, exist_ok=True)
            shutil.copy(cp.cv_path(cp.REPO, lang), target)

    def run_all(self, *args, langs=None):
        """Exit code and output of one run over LANGS."""
        out = io.StringIO()
        with contextlib.redirect_stdout(out), mock.patch.object(cv_md, "LOCALES", langs or LANGS):
            code = cv_md.main(["--root", str(self.root), *args])
        return code, out.getvalue()

    def edit(self, rel, old, new):
        path = self.root / rel
        text = path.read_text(encoding="utf-8")
        self.assertRegex(text, old)
        path.write_text(re.sub(old, new, text, count=1), encoding="utf-8")

    def changed(self, lang):
        """The lines that differ from the repository's cv.md."""
        pair = [cp.read(cp.cv_path(root, lang)).split("\n") for root in (cp.REPO, self.root)]
        self.assertEqual(len(pair[0]), len(pair[1]))
        return [(old, new) for old, new in zip(*pair) if old != new]

    def test_golden_master(self):
        """Generating writes nothing: the repository's files are byte-identical to the output."""
        self.assertEqual(LANGS, sorted(cv_md.LOCALES))
        rc, out = self.run_all()
        self.assertEqual(rc, 0, out)

    def test_one_date_edit_changes_one_line_per_language(self):
        self.edit("_content/career/profile.yaml", r'(id: exp\.bosch\n(?:.*\n)*?    end: )"[\d-]+"', r'\1"2018-11"')
        self.assertEqual(self.run_all()[0], 1)
        self.assertEqual(self.run_all("--write")[0], 0)
        for lang in LANGS:
            (old, new), = self.changed(lang)
            (_, _, period), = cp.dated_lines(new, lang)[0]
            self.assertEqual(period[1], "2018-11", lang)
            self.assertIn("Bosch", old)
        self.assertEqual(self.run_all()[0], 0)

    def test_description_edit_changes_that_language_only(self):
        self.edit(f"{cv_md.DATA}/en.yaml", r"Led the Android team\.", "Led the Android team of six.")
        self.run_all("--write")
        self.assertEqual([lang for lang in LANGS if self.changed(lang)], ["en"])

    def test_hand_edit_of_a_cv_is_found(self):
        self.edit("_content/docs/cv.md", "Led the Android team", "Led an Android team")
        rc, out = self.run_all()
        self.assertEqual(rc, 1)
        self.assertIn("Led an Android team", out)

    def test_closing_a_job_closes_it_in_every_language(self):
        for company in ("Svord Industries", "TN-TECH"):
            self.edit("_content/career/profile.yaml", rf'(company: {company}\n(?:.*\n)*?    end: )""\n    current: true',
                      r'\1"2031-06"\n    current: false')
        self.assertEqual(self.run_all("--write")[0], 0)
        for lang in LANGS:
            ends = [cp.dated_lines(new, lang)[0][0][2][1] for _, new in self.changed(lang)]
            self.assertEqual(ends, ["2031-06"] * 2, lang)

    def test_order_is_the_english_one(self):
        self.edit(f"{cv_md.DATA}/en.yaml", r"(  exp\.deploy:\n    text: .*\n)((?:.*\n)*)", r"\2\1")
        self.assertEqual(self.run_all("--write")[0], 0)
        for lang in LANGS:
            last = cp.dated_lines(cp.read(cp.cv_path(self.root, lang)), lang)[0][-1]
            self.assertEqual(last[2], ("2014-09", "2016-04"), lang)  # Deploy Inc.

    def test_source_edit_hidden_by_the_cv_wording_is_reported(self):
        self.edit(f"{cv_md.DATA}/fr.yaml", r"  exp\.bosch:\n",
                  f"  exp.bosch:\n    url: ' (bosch.example)'\n    replaces: {{url: '{cv_md.checksum(' (bosch.rs)')}'}}\n")
        self.assertEqual(self.run_all("--write")[0], 0)
        self.edit("_content/career/profile.yaml", "https://bosch.rs", "https://bosch.com")
        rc, out = self.run_all("--write")
        self.assertEqual(rc, 1)
        self.assertIn("fr.yaml: exp.bosch.url: the source is now ' (bosch.com)'", out)

    def test_undetermined_writes_nothing(self):
        en, profile, cv = f"{cv_md.DATA}/en.yaml", "_content/career/profile.yaml", "_content/docs/cv.md"
        for rel, old, new in (
                (en, "exp.bosch:", "exp.bsoch:"),
                (en, "tech_label: Tech\n", ""),
                (en, "text: Led the Android team.", "txet: Led the Android team."),
                (en, "text: Led the Android team.", "text: Led the Android team.\n    colour: red"),
                (en, "text: Led the Android team.", "text: |\n      Led\n      the team"),
                (en, "text: Led the Android team.", "text: Led the Android team.\n    role: Boss"),
                (en, "text: Led the Android team.", "text: >\n      Led the team"),
                (en, "present: Present", "present: Now"),
                (f"{cv_md.DATA}/zh.yaml", r"open: '\{start\}", "open: '"),
                (en, r"\{tech_label\}", "{}"),
                (f"{cv_md.DATA}/fr.yaml", r"positions:\n", "positions:\n  exp.unknown:\n    text: x\n"),
                (profile, '"2018-01"', '"2018-13"'),
                (cv, r"(- \*\*.*Bosch)", r"\n\1"),
                (cv, "2025 - Present", "2025 - now"),
                (cv, "^", "\u2028\n")):
            with self.subTest(new):
                before = (self.root / rel).read_text(encoding="utf-8")
                self.edit(rel, old, new)
                self.edit("_content_fr/docs/cv.md", "Bosch", "Bosh")  # a difference that --write would repair
                rc, out = self.run_all("--write")
                self.assertEqual(rc, 2, out)
                self.assertIn("nothing written", out)
                self.assertIn("Bosh", cp.read(self.root / "_content_fr/docs/cv.md"))
                if rel == cv:
                    self.assertEqual(self.run_all()[0], 1)  # a difference outranks, and later languages are still read
                self.edit("_content_fr/docs/cv.md", "Bosh", "Bosch")
                (self.root / rel).write_text(before, encoding="utf-8")


    def test_failed_write_is_undetermined(self):
        self.edit(f"{cv_md.DATA}/en.yaml", r"Led the Android team\.", "Led the Android team of six.")
        cp.cv_path(self.root, "en").chmod(0o444)
        rc, out = self.run_all("--write")
        self.assertEqual(rc, 2, out)
        self.assertIn("not written", out)


class ExitCode(unittest.TestCase):
    def test_script_combines_both_checks(self):
        """verify-cv-positions.sh: a difference (1) outranks everything else that is not 0."""
        with tempfile.TemporaryDirectory(prefix="cv-exit-") as tmp:
            stub = Path(tmp) / "python3"
            stub.write_text('#!/bin/sh\ncase "$1" in *check_positions.py) exit "$DATES";; *cv_md.py) exit "$TEXT";; esac\n')
            stub.chmod(0o755)
            for dates in (0, 1, 2, 127):
                for text in (0, 1, 2, 127):
                    env = {**os.environ, "PATH": f"{tmp}:{os.environ['PATH']}", "DATES": str(dates), "TEXT": str(text)}
                    want = 1 if 1 in (dates, text) else 0 if dates == text == 0 else 2
                    for args in ([], ["--prove-failure"]):
                        run = subprocess.run(["bash", str(cp.REPO / "scripts/verify-cv-positions.sh"), *args], env=env)
                        self.assertEqual(run.returncode, want, (dates, text, args))


if __name__ == "__main__":
    unittest.main()

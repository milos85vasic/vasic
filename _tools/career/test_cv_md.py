"""cv_md.py: the generated position lines are today's text, and a change in the source reaches every CV."""
import contextlib
import io
import re
import shutil
import sys
import tempfile
import unittest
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

    def run_all(self, *args):
        """The worst exit code over LANGS, and the output."""
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            codes = [cv_md.main(["--root", str(self.root), "--lang", lang, *args]) for lang in LANGS]
        return max(codes), out.getvalue()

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

    def test_undetermined_is_never_a_pass(self):
        for rel, old, new in ((f"{cv_md.DATA}/en.yaml", "exp.bosch:", "exp.bsoch:"),
                              (f"{cv_md.DATA}/en.yaml", "tech_label: Tech\n", ""),
                              (f"{cv_md.DATA}/fr.yaml", r"positions:\n", "positions:\n  exp.unknown:\n    text: x\n"),
                              ("_content/docs/cv.md", r"(- \*\*.*Bosch)", r"\n\1")):
            with self.subTest(old):
                before = (self.root / rel).read_text(encoding="utf-8")
                self.edit(rel, old, new)
                self.assertEqual(self.run_all()[0], 2)
                (self.root / rel).write_text(before, encoding="utf-8")


if __name__ == "__main__":
    unittest.main()

"""Paired mutation proof of check_positions.py (canon 1.1): each fault must flip the verdict.

It changes copies of the real files in a temporary directory, one fault at a time.
"""
from __future__ import annotations

import re
import shutil
import sys
import tempfile
from pathlib import Path

from career import check_positions as cp
from career.catalog import LOCALES


def build(root: Path) -> None:
    """A sandbox umbrella."""
    shutil.copytree(cp.REPO / "_content/career", root / "_content/career")
    for path in [cp.cv_path(cp.REPO, lang) for lang in LOCALES] + [cp.REPO / rel for rel in cp.SCRIPTS]:
        target = root / path.relative_to(cp.REPO)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(path, target)


def bump(match: re.Match[str]) -> str:
    """The same text with another last digit, in the same script (Persian stays Persian)."""
    last = match[0][-1]
    return match[0][:-1] + chr(ord(last) + (1 if cp.norm(last) != "9" else -1))


def wrong_year(text: str, nth: int = 2) -> str:
    """Change the first year of the nth position."""
    lines = text.split("\n")
    at = [i for i, line in enumerate(lines) if re.match(r"- \*\*.*·\s*\d", line)][nth]
    lines[at] = re.sub(r"·\s*(?:\d\d/)?\d{4}", bump, lines[at], count=1)
    return "\n".join(lines)


def swap_periods(text: str) -> str:
    """Give two neighbouring closed positions each other's dates."""
    spans = list(re.finditer(r"\d\d/\d{4} – \d\d/\d{4}", text))[:2]
    (a, b) = spans
    return text[:a.start()] + b[0] + text[a.end():b.start()] + a[0] + text[b.end():]


def drop_position(text: str) -> str:
    lines = text.split("\n")
    del lines[[i for i, line in enumerate(lines) if re.match(r"- \*\*.*·\s*\d", line)][1]]
    return "\n".join(lines)


def first_period(text: str) -> str:
    """Change the start of the first MM/YYYY period."""
    return re.sub(r"\d\d/\d{4}", bump, text, count=1)


# (name, file, change or None to delete it, exit code, text of the report)
CASES = [
    ("M1 Persian digits, wrong year", "_content_fa/docs/cv.md", wrong_year, 1, "_content_fa/docs/cv.md:"),
    ("M2 Japanese notation, wrong year", "_content_ja/docs/cv.md", wrong_year, 1, "_content_ja/docs/cv.md:"),
    ("M3 Korean notation, wrong year", "_content_ko/docs/cv.md", wrong_year, 1, "_content_ko/docs/cv.md:"),
    ("M4 English, wrong year", "_content/docs/cv.md", wrong_year, 1, "_content/docs/cv.md:"),
    ("M5 two positions swap dates", "_content_ru/docs/cv.md", swap_periods, 1, "_content_ru/docs/cv.md:"),
    ("M6 a position is missing", "_content_tr/docs/cv.md", drop_position, 1, "English has"),
    ("M7 unknown word for present", "_content_sr/docs/cv.md", lambda t: t.replace("данас", "сутра"), 1,
     "dates not understood"),
    ("M8 date in the Android CV script", cp.SCRIPTS[0], first_period, 1, "cv_android/build.py:"),
    ("M9 the source itself changes", "_content/career/profile.yaml",
     lambda t: re.sub(r'(start: "\d{3})\d(-\d\d")', r"\g<1>0\2", t, count=1), 1, "source "),
    ("M10 a CV source is absent", "_content_de/docs/cv.md", None, 2, "_content_de/docs/cv.md"),
    ("M11 no English CV, no guess", "_content/docs/cv.md", None, 2, "no order to compare"),
    ("M12 a CV script does not parse", cp.SCRIPTS[1], lambda t: "(" + t, 2, "build_ai.py"),
]


def main() -> int:
    failed = caught = 0

    def judge(name: str, rc_want: int, text_want: str, root: Path) -> None:
        nonlocal failed, caught
        bad, undet, _ = cp.run(root)
        rc = 1 if bad else 2 if undet else 0
        good = rc == rc_want and text_want in "\n".join(bad + undet)
        failed += not good
        caught += good and name.startswith("M")
        print(f"{'PASS' if good else 'FAIL'} {name}: rc {rc}, expected {rc_want}")
        if not good:
            print("\n".join(f"     {line}" for line in (bad + undet)[:4]))

    with tempfile.TemporaryDirectory(prefix="check-positions-") as tmp:
        root = Path(tmp)
        build(root)
        judge("C0 nothing changed", 0, "", root)
        for name, rel, change, rc, text in CASES:
            path = root / rel
            before = path.read_text(encoding="utf-8")
            after = None if change is None else change(before)
            if after == before:
                failed += 1
                print(f"FAIL {name}: the mutation changed nothing")
                continue
            if after is None:
                path.unlink()
            else:
                path.write_text(after, encoding="utf-8")
            judge(name, rc, text, root)
            path.write_text(before, encoding="utf-8")
    print(f"prove_check_positions: {caught} mutations caught, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())

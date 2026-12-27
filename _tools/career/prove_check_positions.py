"""Paired mutation proof of check_positions.py (canon 1.1): each fault must flip the verdict.

The umbrella files are copies of the real ones, the site is built here from the
same source, and `pdftotext` is a stand-in that prints the file. So the proof
shows that the checker detects; only a normal run says anything about the real files.
"""
from __future__ import annotations

import os
import re
import shutil
import sys
import tempfile
from html import escape
from pathlib import Path

from career import model, resolve
from career import check_positions as cp
from career.catalog import LOCALES


def month(value: str) -> str:
    return "/".join(reversed(value.split("-")))


def written(period: cp.Period, now: str = "Present") -> str:
    return f"{month(period[0])} - {now if period[1] == cp.OPEN else month(period[1])}"


def build(root: Path) -> Path:
    """A sandbox umbrella with a site that agrees with it."""
    shutil.copytree(cp.REPO / "_content/career", root / "_content/career")
    for path in [cp.cv_path(cp.REPO, lang) for lang in LOCALES] + [cp.REPO / rel for rel in cp.SCRIPTS]:
        target = root / path.relative_to(cp.REPO)
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy(path, target)
    site = root / "milosvasic.ru"
    mdl = model.load_model(root)
    positions = {p.id: p for p in map(cp.Position, mdl.profile.raw["experience"])}
    order, _ = cp.english_order(root, list(positions.values()))
    listed = [positions[pid] for pid in order]

    def put(rel: str, text: str) -> None:
        (site / rel).parent.mkdir(parents=True, exist_ok=True)
        (site / rel).write_text(text, encoding="utf-8")

    put("README.md", "".join(
        f"- {p.company} - Town, from {month(p.period[0])}"
        + ("" if p.period[1] == cp.OPEN else f" until {month(p.period[1])}") + ", Role\n" for p in listed))
    words = {"en": "Present", "sr-latn": "danas", "ru": "настоящее время"}
    for name, lang in cp.SRC_COPIES.items():
        put(f"downloads/src/{name}", "## Jobs\n" + "".join(
            f"- **Role — {p.company}**, Town · {written(p.period, words[lang])}. Text.\n" for p in listed))
    for area in mdl.areas:
        area.experience = [*area.experience, *area.page_experience]
        for lang in LOCALES:
            jobs = resolve.resolve(mdl, area.id, lang, root=root)["experience"]
            put(f"expertise/{area.id}/" + ("" if lang == "en" else f"{lang}/") + "index.html", "".join(
                f'<p class="mv-area-exp__role">{escape(j["role"])} — {escape(j["period"])}</p>\n' for j in jobs))
    for lang in LOCALES:
        put(f"downloads/Milos_Vasic_CV_{lang.upper()}.pdf", cp.read(cp.cv_path(root, lang)))
    put("assets/pdf/Milos_Vasic_CV_EN.pdf", cp.read(cp.cv_path(root, "en")))
    for pdf, script in cp.SCRIPT_PDFS.items():
        put(pdf, cp.read(root / script))
    return site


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


def reverse_periods(text: str) -> str:
    """What pdftotext makes of a right-to-left line: `end – start`."""
    return re.sub(r"(\d\d/\d{4})( – )(\d\d/\d{4})", r"\3\2\1", text)


def first_period(text: str) -> str:
    """Change the start of the first MM/YYYY period."""
    return re.sub(r"\d\d/\d{4}", bump, text, count=1)


# (name, file, change or None to delete it, umbrella only, exit code, text of the report)
SITE = "milosvasic.ru/"
CASES = [
    ("M1 Persian digits, wrong year", "_content_fa/docs/cv.md", wrong_year, True, 1, "_content_fa/docs/cv.md:"),
    ("M2 Japanese notation, wrong year", "_content_ja/docs/cv.md", wrong_year, True, 1, "_content_ja/docs/cv.md:"),
    ("M3 Korean notation, wrong year", "_content_ko/docs/cv.md", wrong_year, True, 1, "_content_ko/docs/cv.md:"),
    ("M4 English, wrong year", "_content/docs/cv.md", wrong_year, True, 1, "_content/docs/cv.md:"),
    ("M5 two positions swap dates", "_content_ru/docs/cv.md", swap_periods, True, 1, "_content_ru/docs/cv.md:"),
    ("M6 a position is missing", "_content_tr/docs/cv.md", drop_position, True, 1, "English has"),
    ("M7 unknown word for present", "_content_sr/docs/cv.md", lambda t: t.replace("данас", "сутра"), True, 1,
     "dates not understood"),
    ("M8 date in the Android CV script", cp.SCRIPTS[0], first_period, True, 1, "cv_android/build.py:"),
    ("M9 the source itself changes", "_content/career/profile.yaml",
     lambda t: re.sub(r'(start: "\d{3})\d(-\d\d")', r"\g<1>0\2", t, count=1), True, 1, "source "),
    ("M10 a CV source is absent", "_content_de/docs/cv.md", None, True, 2, "_content_de/docs/cv.md"),
    ("M11 no English CV, no guess", "_content/docs/cv.md", None, True, 2, "no order to compare"),
    ("M12 a CV script does not parse", cp.SCRIPTS[1], lambda t: "(" + t, True, 2, "build_ai.py"),
    ("M13 site README", SITE + "README.md", first_period, False, 1, "site README.md:"),
    ("M14 site source copy", SITE + "downloads/src/cv.ru.md", wrong_year, False, 1, "downloads/src/cv.ru.md:"),
    ("M15 one expertise page", SITE + "expertise/go/index.html",
     lambda t: re.sub(r"— [^<]*?\d{4}", bump, t, count=1), False, 1, "expertise/go/index.html"),
    ("M16 stale public PDF", SITE + "downloads/Milos_Vasic_CV_FA.pdf", wrong_year, False, 1, "CV_FA.pdf:missing"),
    ("M17 stale start of a current job in a PDF", SITE + "downloads/Milos_Vasic_CV_DE.pdf",
     lambda t: re.sub(r"(· \d\d/20\d)\d( – Gegenwart)", r"\g<1>1\2", t), False, 1, "CV_DE.pdf:missing start"),
    ("M18 a PDF is absent", SITE + "downloads/Milos_Vasic_CV_FR.pdf", None, False, 2, "CV_FR.pdf"),
    ("C1 right-to-left PDF text is accepted", SITE + "downloads/Milos_Vasic_CV_AR.pdf", reverse_periods, False, 0, ""),
]


def main() -> int:
    failed = caught = 0

    def judge(name: str, rc_want: int, text_want: str, root: Path, site: Path | None) -> None:
        nonlocal failed, caught
        bad, undet, _ = cp.run(root, site)
        rc = 1 if bad else 2 if undet else 0
        good = rc == rc_want and text_want in "\n".join(bad + undet)
        failed += not good
        caught += good and name.startswith("M")
        print(f"{'PASS' if good else 'FAIL'} {name}: rc {rc}, expected {rc_want}")
        if not good:
            print("\n".join(f"     {line}" for line in (bad + undet)[:4]))

    old_path = os.environ["PATH"]
    with tempfile.TemporaryDirectory(prefix="check-positions-") as tmp:
        root = Path(tmp) / "umbrella"
        site = build(root)
        stub = Path(tmp) / "bin"
        stub.mkdir()
        (stub / "pdftotext").write_text('#!/bin/sh\nexec cat "$2"\n')
        (stub / "pdftotext").chmod(0o755)
        os.environ["PATH"] = f"{stub}:{old_path}"
        try:
            judge("C0 nothing changed", 0, "", root, site)
            for name, rel, change, umbrella_only, rc, text in CASES:
                path = (root / rel).resolve()
                before = path.read_text(encoding="utf-8")
                if change is None:
                    path.unlink()
                else:
                    after = change(before)
                    if after == before:
                        failed += 1
                        print(f"FAIL {name}: the mutation changed nothing")
                        continue
                    path.write_text(after, encoding="utf-8")
                judge(name, rc, text, root, None if umbrella_only else site)
                path.write_text(before, encoding="utf-8")
            os.environ["PATH"] = str(root)
            judge("M19 pdftotext is not installed", 2, "pdftotext is not installed", root, site)
            judge("M20 the site is absent", 2, "README.md", root, root / "none")
        finally:
            os.environ["PATH"] = old_path
    print(f"prove_check_positions: {caught} mutations caught, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())

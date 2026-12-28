"""Paired mutation proof of check_positions.py (canon 1.1): each fault must flip the verdict.

It changes copies of the real files in a temporary directory, one fault at a time.
The site is built there from the same source, and `pdftotext` is a stand-in that prints
the file; only a normal run says anything about the real site and its PDFs.
"""
from __future__ import annotations

import contextlib
import io
import os
import re
import shutil
import sys
import tempfile
from pathlib import Path

from career import check_positions as cp
from career import expertise_pages, model, resolve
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
    listed = [cp.Position(job) for job in mdl.profile.raw["experience"]]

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
            doc = resolve.resolve(mdl, area.id, lang, root=root)
            put(f"expertise/{area.id}/" + ("" if lang == "en" else f"{lang}/") + "index.html",
                expertise_pages.render_experience(doc) + expertise_pages.render_timeline(doc))
    since = f"\n{mdl.profile.raw['identity']['since']}"
    for lang in LOCALES:
        put(f"downloads/Milos_Vasic_CV_{lang.upper()}.pdf", cp.read(cp.cv_path(root, lang)) + since)
    put("assets/pdf/Milos_Vasic_CV_EN.pdf", cp.read(cp.cv_path(root, "en")) + since)
    for pdf, script in cp.SCRIPT_PDFS.items():
        put(pdf, cp.script_text(root / script))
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


def swap_employers(text: str) -> str:
    """Two employers trade lines and the dates stay where they were."""
    return text.replace("Harness", "\0").replace("Leica Geosystems", "Harness").replace("\0", "Leica Geosystems")


def drop_position(text: str) -> str:
    lines = text.split("\n")
    del lines[[i for i, line in enumerate(lines) if re.match(r"- \*\*.*·\s*\d", line)][1]]
    return "\n".join(lines)


def wrong_end(text: str) -> str:
    """Change the end of the first closed MM/YYYY period."""
    return re.sub(r"\d\d/\d{4} [-–] \d\d/\d{4}", bump, text, count=1)


def wrong_start_of_present(text: str) -> str:
    return re.sub(r"· \d\d/\d{4}(?= – Gegenwart)", bump, text)


def reverse_periods(text: str) -> str:
    """What pdftotext makes of a right-to-left line: `end – start`."""
    return re.sub(r"(\d\d/\d{4})( – )(\d\d/\d{4})", r"\3\2\1", text)


def swap_ends(text: str) -> str:
    """Two closed periods trade their ends, so every date still occurs as often as before."""
    first, second = list(re.finditer(r"(?<= – )\d\d/\d{4}", text))[:2]
    return text[:first.start()] + second[0] + text[first.end():second.start()] + first[0] + text[second.end():]


def any_date(text: str) -> str:
    """Change the first date of a position, or of a page."""
    return re.sub(r"(?:(?<=· )|(?<=from )|(?<=\n)(?=\d\d/))(?:\d\d/)?\d{4}|(?<= — )[^<]*?(?:19|20)\d\d", bump, text, count=1)


# (name, file, change or None to delete it, exit code, text of the report); the site is read when the file is in it
SITE = "milosvasic.ru/"
CASES = [
    ("M1 Persian digits, wrong year", "_content_fa/docs/cv.md", wrong_year, 1, "_content_fa/docs/cv.md:"),
    ("M2 Japanese notation, wrong year", "_content_ja/docs/cv.md", wrong_year, 1, "_content_ja/docs/cv.md:"),
    ("M3 Korean notation, wrong year", "_content_ko/docs/cv.md", wrong_year, 1, "_content_ko/docs/cv.md:"),
    ("M4 English, wrong year", "_content/docs/cv.md", wrong_year, 1, "_content/docs/cv.md:"),
    ("M5 two employers trade lines", "_content_ru/docs/cv.md", swap_employers, 1, "Harness is"),
    ("M6 a position is missing", "_content_tr/docs/cv.md", drop_position, 1, "is []"),
    ("M7 unknown word for present", "_content_sr/docs/cv.md", lambda t: t.replace("данас", "сутра"), 1,
     "dates not understood"),
    ("M8 an id the profile does not have, Android CV", cp.SCRIPTS[0], lambda t: t.replace('"exp.harness"', '"exp.harnes"'), 2,
     "not an experience id"),
    ("M9 the source itself changes", "_content/career/profile.yaml",
     lambda t: re.sub(r'start: "\d{4}(?=-)', bump, t, count=1), 1, "source "),
    ("M10 a CV source is absent", "_content_de/docs/cv.md", None, 2, "_content_de/docs/cv.md"),
    ("M11 a hand-typed period in the AI CV script", cp.SCRIPTS[1],
     lambda t: t.replace('(None, "Founder, AI platforms", "Vasic Digital and HelixDevelopment"', '(None, "Founder, AI platforms", "Bosch"').replace('"Open source"', '"09/2023 - 12/2024"'), 1, "build_ai.py"),
    ("M12 a CV script does not parse", cp.SCRIPTS[1], lambda t: "(" + t, 2, "build_ai.py"),
    ("M13 a CV script has another structure", cp.SCRIPTS[1], lambda t: t.replace("POSITIONS = [", "POSITIONS = [(1,),"), 2,
     "build_ai.py"),
    ("M14 a second POSITIONS list", cp.SCRIPTS[0], lambda t: t + "\nPOSITIONS += []\n", 2, "one plain list"),
    ("M15 end date in a translation", "_content_de/docs/cv.md", wrong_end, 1, "_content_de/docs/cv.md:"),
    ("M16 end date in English", "_content/docs/cv.md", wrong_end, 1, "_content/docs/cv.md:"),
    ("M17 a line occurs twice", "_content_es/docs/cv.md", lambda t: re.sub(r"(- \*\*.*Bosch.*\n)", r"\1\1", t), 1, "Bosch is"),
    ("M18 text after the end date", "_content_kk/docs/cv.md", lambda t: re.sub(r"(– \d\d/\d{4})\. ", r"\1 – 2030. ", t, count=1), 1,
     "dates not understood"),
    ("M19 site README", SITE + "README.md", lambda t: re.sub(r"until \d\d/\d{4}", bump, t, count=1), 1, "site README.md:"),
    ("M20 site source copy", SITE + "downloads/src/cv.ru.md", wrong_year, 1, "downloads/src/cv.ru.md:"),
    ("M21 two employers trade places on a page", SITE + "expertise/mobile/fr/index.html", swap_employers, 1,
     "mobile/fr/index.html"),
    ("M22 a job closes, its PDF is old", "_content_de/docs/cv.md",
     lambda t: re.sub(r"(· (?:\d\d/)?\d{4} – )(?:Gegenwart|heute)", r"\g<1>06/2031", t, count=1), 1, "CV_DE.pdf:missing 2031-06"),
    ("M23 start of a current job in a PDF", SITE + "downloads/Milos_Vasic_CV_DE.pdf", wrong_start_of_present, 1,
     "CV_DE.pdf:unexpected"),
    ("M31 a wrong start in a PDF is another job's date", SITE + "downloads/Milos_Vasic_CV_FR.pdf",
     lambda t: re.sub(r"· \d\d/\d{4}(?= – auj)", re.search(r"· \d\d/\d{4}(?= – \d)", t)[0], t, count=1), 1,
     "CV_FR.pdf:unexpected"),
    ("M34 two jobs trade end dates in a PDF", SITE + "downloads/Milos_Vasic_CV_ES.pdf", swap_ends, 1, "CV_ES.pdf:unexpected"),
    ("M35 a wrong year in the timeline", SITE + "expertise/go/ja/index.html",
     lambda t: re.sub(r'timeline__year">\d{4}', bump, t, count=1), 1, "go/ja/index.html:timeline"),
    ("M36 a job occurs twice on a page", SITE + "expertise/go/index.html",
     lambda t: re.sub(r'(<li class="mv-area-exp">.*?</header>)', r"\1\1", t, count=1, flags=re.S), 1, "occur twice"),
    ("M37 a README line with bare years", SITE + "README.md", lambda t: t + "- Bosch - Town, from 2010 to 2016, Role\n", 1,
     "README.md:"),
    ("M38 a stray copy in Russian", "_content_ru/docs/cv.md",
     lambda t: t + "\n- **X — Bosch** (01/2015 – 02/2016)\n", 1, "outside the position list"),
    ("C3 a date in REFERENCES, which is not printed", cp.SCRIPTS[0],
     lambda t: re.sub(r'(?s)(REFERENCES = \[.*?\d\d/)\d{4}', bump, t, count=1), 0, "191 parts"),
    ("M24 a PDF is absent", SITE + "downloads/Milos_Vasic_CV_FR.pdf", None, 2, "CV_FR.pdf"),
    ("M25 an unknown employer", "_content/docs/cv.md", lambda t: t.replace("— Bosch**", "— Acme**"), 1, "0 known employers"),
    ("M26 a stray copy after the list", "_content/docs/cv.md",
     lambda t: t + "\n- **Developer — Bosch**, Town · 01/2015 – 02/2016. Text.\n", 1, "outside the position list"),
    ("M27 a stray copy with dates in brackets", "_content_sr/docs/cv.md",
     lambda t: re.sub(r"(\n- \*\*.*Bosch)", r"\n- **X — Bosch** (01/2015 – 02/2016)\1", t, count=1), 1, "dates not understood"),
    ("M40 EXPERIENCE is reassigned after the derivation", cp.SCRIPTS[1], lambda t: t + "\nEXPERIENCE = []\n", 2, "EXPERIENCE is not"),
    ("M41 a row is appended to EXPERIENCE", cp.SCRIPTS[1],
     lambda t: t + "\nEXPERIENCE.append(('Dev', 'Bosch', 'Town', '01/1999 - 02/1999', 'x', 'y'))\n", 2, "EXPERIENCE is not"),
    ("M42 a cell of EXPERIENCE is replaced", cp.SCRIPTS[0], lambda t: t + "\nEXPERIENCE[3] = ()\n", 2, "EXPERIENCE is not"),
    ("M43 EXPERIENCE is a literal list", cp.SCRIPTS[1], lambda t: t.replace("EXPERIENCE = positions.experience(POSITIONS)", "EXPERIENCE = []"), 2, "EXPERIENCE is not"),
    ("M28 the list of a CV script is changed later", cp.SCRIPTS[0], lambda t: t + "\nPOSITIONS.append(())\n", 2, "one plain list"),
    ("C2 a period in the education section", "_content_de/docs/cv.md",
     lambda t: t + "\n- **M.Sc. — University**, Town · 2004 – 2008.\n", 0, ""),
    ("C1 right-to-left PDF text is accepted", SITE + "downloads/Milos_Vasic_CV_AR.pdf", reverse_periods, 0, ""),
]


def main() -> int:
    failed = caught = 0

    def judge(name: str, rc_want: int, text_want: str, root: Path, *more: str) -> None:
        nonlocal failed, caught
        out = io.StringIO()
        with contextlib.redirect_stdout(out):
            rc = cp.main(["--root", str(root), *more])  # the real exit code
        good = rc == rc_want and text_want in out.getvalue()
        failed += not good
        caught += good and name.startswith("M")
        print(f"{'PASS' if good else 'FAIL'} {name}: rc {rc}, expected {rc_want}")
        if not good:
            print(out.getvalue()[:600])

    with tempfile.TemporaryDirectory(prefix="check-positions-") as tmp:
        root, stub = Path(tmp) / "umbrella", Path(tmp) / "bin"
        site = build(root)
        stub.mkdir()
        (stub / "pdftotext").write_text('#!/bin/sh\nexec cat "$2"\n')
        (stub / "pdftotext").chmod(0o755)
        path_before = os.environ["PATH"]
        os.environ["PATH"] = f"{stub}:{path_before}"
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
            judge(name, rc, text, root, *([] if rel.startswith(SITE) or ".pdf" in text or "191" in text else ["--umbrella-only"]))
            path.write_text(before, encoding="utf-8")
        # Every site copy gets a wrong date at the same time, and each one has to be named.
        before = {path: path.read_text(encoding="utf-8") for path in site.rglob("*") if path.is_file()}
        for path, text in before.items():
            path.write_text(any_date(text), encoding="utf-8")
        bad = "\n".join(cp.run(root, site)[0])
        silent = [path.name for path in before if f"site {path.relative_to(site)}:" not in bad]
        failed += bool(silent)
        caught += not silent
        print(f"{'FAIL' if silent else 'PASS'} M32 a wrong date in each of {len(before)} site copies; silent: {silent}")
        for path, text in before.items():
            path.write_text(text, encoding="utf-8")
        os.environ["PATH"] = str(root)
        judge("M29 pdftotext is not installed", 2, "pdftotext is not installed", root)
        profile = root / "_content/career/profile.yaml"
        text = profile.read_text(encoding="utf-8")
        profile.write_text(re.sub(r"\n  since:.*", "", text), encoding="utf-8")
        judge("M39 the profile has no since year", 2, "since", root)
        profile.write_text(text, encoding="utf-8")
        site.rename(root / "moved")
        judge("M33 the default site is absent", 2, "README.md", root)
        judge("M30 the site is absent", 2, "README.md", root, "--site", str(root / "none"))
        os.environ["PATH"] = path_before
    print(f"prove_check_positions: {caught} mutations caught, {failed} failed")
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())

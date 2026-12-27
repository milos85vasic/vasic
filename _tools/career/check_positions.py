#!/usr/bin/env python3
"""check_positions.py -- every copy of a position's dates equals profile.yaml (VSC-537, slice S1).

The `experience:` list of _content/career/profile.yaml is the source of every
position: employer, start and end. Many files repeat those dates by hand or by
generation, in 15 languages and several notations. This read-only check
normalises digits, dashes and notations and compares every copy:

  cv.md          _content[_<lang>]/docs/cv.md, 15 files. English is matched by
                 employer; the others must hold the same periods in the English order.
  cv_android     the EXPERIENCE lists of _tools/cv_android/build.py and build_ai.py
  site sources   README.md and downloads/src/cv*.md
  site pages     expertise/<area>[/<lang>]/index.html, against the career engine
  site PDFs      the public CV PDFs, against the cv.md they are built from

Usage:
    check_positions.py [--root DIR] [--site DIR] [--umbrella-only]
    check_positions.py --prove-failure

--site defaults to <root>/milosvasic.ru. Descriptions are not compared here.

Exit: 0 all equal | 1 a difference | 2 could not determine (never a pass).
A difference outranks an undetermined part; both are printed.
"""
from __future__ import annotations

import argparse
import ast
import html
import re
import shutil
import subprocess
import sys
import unicodedata
from collections import Counter
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # -> _tools

from career import model, resolve  # noqa: E402
from career.catalog import LOCALES  # noqa: E402

REPO = Path(__file__).resolve().parents[2]
SCRIPTS = ("_tools/cv_android/build.py", "_tools/cv_android/build_ai.py")
#: downloads/src copies and the language each is written in ("sr-latn": Serbian, Latin script).
SRC_COPIES = {"cv.md": "en", "cv_original.md": "en", "cv.sr.md": "sr-latn",
              "cv_translated.md": "sr-latn", "cv.ru.md": "ru"}
#: PDFs of the two standalone scripts, and the unlinked copy of the English CV.
SCRIPT_PDFS = {"downloads/Milos_Vasic_CV_Android_Mobile_FullStack_EN.pdf": SCRIPTS[0],
               "downloads/Milos_Vasic_CV_AI_Engineer_EN.pdf": SCRIPTS[1]}
#: Decided differences: positions a standalone CV leaves out, and the word its undated entry has for dates.
OMITTED = {SCRIPTS[1]: {"exp.redelf"}}
UNDATED = "Open source"
#: The accepted words for "until now"; any other word is reported, not guessed.
PRESENT = {
    "en": "Present", "ar": "الحاضر", "be": "цяпер", "de": "Gegenwart|heute", "es": "Presente",
    "fa": "اکنون", "fr": "aujourd[’']hui", "hi": "वर्तमान", "ja": "現在", "kk": "қазір", "ko": "현재",
    "ru": "(?:по )?настоящее время", "sr": "данас", "sr-latn": "danas", "tr": "Günümüz", "zh": "至今",
}
OPEN = "present"
_DATE = (r"(?:\d{4} ?[年년] ?\d{1,2} ?[月월]|\d{2}/\d{4}|\d{4}\.\d{2}|\d{4} ?[年년]?)")
_SEP = r"\s*[-~〜]\s*"
Period = tuple[str, str]


class Undetermined(Exception):
    """A part could not be checked; never a pass and never a finding."""


def norm(text: str) -> str:
    """ASCII digits, one dash, single spaces, no bidi or zero-width-joiner controls."""
    out = []
    for char in text:
        if unicodedata.category(char) == "Nd":
            char = str(unicodedata.decimal(char))
        elif char in "‐‑‒–—―":
            char = "-"
        elif unicodedata.category(char) == "Cf":
            continue
        out.append(char)
    return re.sub(r"\s+", " ", "".join(out))


def iso(token: str) -> str:
    """One written date as YYYY-MM or YYYY."""
    parts = re.findall(r"\d+", token)
    if len(parts) == 1:
        return parts[0]
    year, month = parts if len(parts[0]) == 4 else reversed(parts)
    return f"{year}-{int(month):02d}"


def period_re(lang: str) -> re.Pattern[str]:
    # The Chinese "至今" ("until now") may follow the date without a dash.
    now = norm(PRESENT[lang])
    return re.compile(rf"({_DATE})(?:{_SEP}({_DATE}|{now})|\s*(至今))(?!\d)")


def as_period(match: re.Match[str]) -> Period:
    end = match[2] or match[3]
    return iso(match[1]), iso(end) if end[0].isdigit() else OPEN


def show(period: Period) -> str:
    return f"{period[0]}..{period[1]}"


class Position:
    def __init__(self, job: dict) -> None:
        self.id = str(job["id"])
        self.company = str(job["company"])
        self.period: Period = (str(job["start"]), str(job.get("end") or OPEN))


def dated_lines(text: str, lang: str) -> tuple[list[tuple[int, str, Period]], list[str]]:
    """The `- **role — employer** ... · DATES. ...` lines, and those whose dates do not parse.

    The Experience heading is translated, so the section is the one that holds periods;
    a single year elsewhere (education) is no position.
    """
    found, odd, dated_sections = [], [], set()
    pattern = period_re(lang)
    section = 0
    for number, raw in enumerate(text.splitlines(), 1):
        section += raw.startswith("## ")
        line = norm(raw)
        dot = re.search(r"· ?(?=\d)", line) if raw.startswith("- **") else None
        if not dot:
            continue
        match = pattern.match(line, dot.end())
        if match:
            found.append((number, line, as_period(match)))
            dated_sections.add(section)
        else:
            odd.append((section, f"{number}: dates not understood: {line[dot.end():dot.end() + 40]!r}"))
    return found, [message for where, message in odd if where in dated_sections]


def by_employer(entries: list[tuple[str, str, Period]], positions: list[Position],
                omitted: frozenset | set = frozenset()) -> tuple[list[str], list[str]]:
    """Match (where, text, period) to positions by employer: (ids in file order, findings)."""
    order, bad = [], []
    for where, text, period in entries:
        hits = [p for p in positions if norm(p.company) in text]
        if len(hits) != 1:
            bad.append(f"{where}: {len(hits)} known employers in {text[:60]!r}")
            continue
        order.append(hits[0].id)
        if hits[0].period != period:
            bad.append(f"{where}: {hits[0].id} is {show(period)}, source {show(hits[0].period)}")
    count = Counter(order)
    for p in positions:
        expected = 0 if p.id in omitted else 1
        if count[p.id] != expected:
            bad.append(f"{p.id} occurs {count[p.id]} times, expected {expected}")
    return order, bad


def in_order(found: list[tuple[int, str, Period]], order: list[str], positions: list[Position]) -> list[str]:
    source = {p.id: p.period for p in positions}
    if not order:
        raise Undetermined("the English CV gives no order to compare with")
    if len(found) != len(order):
        return [f"{len(found)} dated positions, English has {len(order)}"]
    return [f"{number}: {pid} is {show(period)}, source {show(source[pid])}"
            for (number, _, period), pid in zip(found, order) if period != source[pid]]


def read(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError as err:
        raise Undetermined(f"{path}: {err.strerror}") from None


def cv_path(root: Path, lang: str) -> Path:
    return root / ("_content" if lang == "en" else f"_content_{lang}") / "docs/cv.md"


def check_markdown(path: Path, lang: str, order: list[str], positions: list[Position]) -> list[str]:
    found, bad = dated_lines(read(path), lang)
    return bad + in_order(found, order, positions)


def english_order(root: Path, positions: list[Position]) -> tuple[list[str], list[str]]:
    found, bad = dated_lines(read(cv_path(root, "en")), "en")
    # The employer stands in the bold head; a description may name another one.
    heads = [(str(number), line.split("**")[1], period) for number, line, period in found]
    order, more = by_employer(heads, positions)
    return order, bad + more


def script_entries(path: Path) -> list[tuple[str, str, Period]]:
    """(line, employer, period) of the EXPERIENCE tuples (role, employer, location, period, ...)."""
    for node in ast.parse(read(path)).body:
        if isinstance(node, ast.Assign) and getattr(node.targets[0], "id", "") == "EXPERIENCE":
            out = []
            for item in node.value.elts:
                employer, dates = (norm(ast.literal_eval(item.elts[i])) for i in (1, 3))
                if dates == UNDATED:
                    continue
                match = period_re("en").fullmatch(dates)
                out.append((str(item.lineno), employer, as_period(match) if match else (dates, "?")))
            return out
    raise Undetermined(f"{path}: no EXPERIENCE list")


def readme_entries(text: str) -> list[tuple[str, str, Period]]:
    """The `- Employer - place, from MM/YYYY[ until MM/YYYY], role` lines."""
    out = []
    for number, line in enumerate(text.splitlines(), 1):
        match = re.match(rf"- (.*?), from ({_DATE})(?: until ({_DATE}))?,", norm(line))
        if match:
            out.append((str(number), match[1].split(" - ")[0], (iso(match[2]), iso(match[3]) if match[3] else OPEN)))
    return out


def check_pages(root: Path, site: Path, mdl: model.Model) -> list[str]:
    bad = []
    for area in mdl.areas:
        area.experience = [*area.experience, *area.page_experience]  # as expertise_pages.generate()
        for lang in LOCALES:
            rel = f"expertise/{area.id}/" + ("" if lang == "en" else f"{lang}/") + "index.html"
            want = [job["period"] for job in resolve.resolve(mdl, area.id, lang, root=root)["experience"]]
            roles = re.findall(r'<p class="mv-area-exp__role">(.*?)</p>', read(site / rel))
            got = [html.unescape(role).rsplit(" — ", 1)[-1] for role in roles]
            if got != want:
                extra = [p for p in got if p not in want]
                missing = [p for p in want if p not in got]
                bad.append(f"{rel}: periods differ: page only {extra}, source only {missing}")
    return bad


def pdf_text(path: Path) -> str:
    if not shutil.which("pdftotext"):
        raise Undetermined("pdftotext is not installed")
    if not path.is_file():
        raise Undetermined(f"{path}: no such file")
    run = subprocess.run(["pdftotext", "-q", str(path), "-"], capture_output=True, timeout=60)
    if run.returncode != 0:
        raise Undetermined(f"{path}: pdftotext exits {run.returncode}")
    return norm(run.stdout.decode("utf-8", "replace"))


def check_pdf(path: Path, source_text: str, positions: list[Position]) -> list[str]:
    """Closed periods of the PDF equal those of its source; every open start is present.

    A right-to-left line extracts as `end - start`, so a period counts as an unordered pair.
    """
    closed = re.compile(rf"(?<![\d/])({_DATE}){_SEP}({_DATE})(?![\d/])")

    def pairs(text: str) -> set[Period]:
        return {tuple(sorted((iso(a), iso(b)))) for a, b in closed.findall(text) if len(iso(a)) == len(iso(b)) == 7}

    text = pdf_text(path)
    got, want = pairs(text), pairs(norm(source_text))
    bad = [f"missing {show(p)}" for p in sorted(want - got)] + [f"unexpected {show(p)}" for p in sorted(got - want)]
    dates = {iso(token) for token in re.findall(rf"(?<![\d/]){_DATE}", text)}
    return bad + [f"missing start {p.period[0]} of {p.id}"
                  for p in positions if p.period[1] == OPEN and p.period[0] not in dates]


def run(root: Path, site: Path | None) -> tuple[list[str], list[str], int]:
    """(findings, undetermined parts, number of parts checked)."""
    bad: list[str] = []
    undet: list[str] = []
    done = 0

    def part(name: str, check) -> None:
        nonlocal done
        try:
            bad.extend(f"{name}:{finding}" for finding in check())
            done += 1
        except (Undetermined, SyntaxError, ValueError, subprocess.TimeoutExpired) as err:  # also an unreadable file
            undet.append(f"{name}: {err}")

    try:
        mdl = model.load_model(root)
        positions = [Position(job) for job in mdl.profile.raw["experience"]]
    except Exception as err:  # noqa: BLE001 -- no source, so nothing can be compared
        return [], [f"profile.yaml: {err!r}"], 0
    if mdl.errors:
        return [], [f"profile.yaml: {error}" for error in mdl.errors], 0
    order: list[str] = []

    def english() -> list[str]:
        order[:], found = english_order(root, positions)
        return found

    part("_content/docs/cv.md", english)
    for lang in LOCALES[1:]:
        part(f"_content_{lang}/docs/cv.md", lambda: check_markdown(cv_path(root, lang), lang, order, positions))
    for rel in SCRIPTS:
        part(rel, lambda: by_employer(script_entries(root / rel), positions, OMITTED.get(rel, set()))[1])
    if site is None:
        return bad, undet, done
    part("site README.md", lambda: by_employer(readme_entries(read(site / "README.md")), positions)[1])
    for name, lang in SRC_COPIES.items():
        part(f"site downloads/src/{name}", lambda: check_markdown(site / "downloads/src" / name, lang, order, positions))
    part("site pages", lambda: check_pages(root, site, mdl))
    pdfs = {f"downloads/Milos_Vasic_CV_{lang.upper()}.pdf": cv_path(root, lang) for lang in LOCALES}
    pdfs["assets/pdf/Milos_Vasic_CV_EN.pdf"] = cv_path(root, "en")
    pdfs.update({pdf: root / script for pdf, script in SCRIPT_PDFS.items()})
    for rel, source in pdfs.items():
        listed = [p for p in positions if p.id not in OMITTED.get(SCRIPT_PDFS.get(rel, ""), ())]
        part(f"site {rel}", lambda: check_pdf(site / rel, read(source), listed))
    return bad, undet, done


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Compare every copy of a position's dates with profile.yaml.")
    ap.add_argument("--root", type=Path, default=REPO)
    ap.add_argument("--site", type=Path)
    ap.add_argument("--umbrella-only", action="store_true", help="skip the site repository")
    ap.add_argument("--prove-failure", action="store_true")
    args = ap.parse_args(argv)
    if args.prove_failure:
        from career import prove_check_positions
        return prove_check_positions.main()
    site = None if args.umbrella_only else args.site or args.root / "milosvasic.ru"
    bad, undet, done = run(args.root, site)
    for line in bad:
        print(f"FAIL {line}")
    for line in undet:
        print(f"UNDETERMINED {line}")
    print(f"check_positions: {done} parts checked, {len(bad)} differences, {len(undet)} undetermined"
          + (" (site not checked: --umbrella-only)" if site is None else ""))
    return 1 if bad else 2 if undet else 0


if __name__ == "__main__":
    sys.exit(main())

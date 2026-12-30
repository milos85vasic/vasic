#!/usr/bin/env python3
"""check_positions.py -- every copy of a position's dates equals profile.yaml (VSC-537, slice S1).

The `experience:` list of _content/career/profile.yaml is the source of every
position: employer, start and end. Many files repeat those dates by hand or by
generation, in 15 languages and several notations. This read-only check
normalises digits, dashes and notations and compares every copy:

  cv.md          _content[_<lang>]/docs/cv.md, 15 files
  cv_android     the POSITIONS lists of _tools/cv_android/build.py and build_ai.py
  site sources   README.md and downloads/src/cv*.md
  site pages     expertise/<area>[/<lang>]/index.html, against the career engine
  site PDFs      the public CV PDFs, against the file they are built from

Each line is matched to its position by the employer's name on that line. Two
positions at one employer are compared together, without telling them apart.
Of a PDF the dates, how often each occurs and which two form a period are compared,
not the employer next to them: its text is extracted in another order.

Not covered: descriptions; the order of the positions; the REFERENCES list of
build.py, which holds dates but is not printed; README.pdf, which is not published.

Usage:
    check_positions.py [--root DIR] [--site DIR] [--umbrella-only]
    check_positions.py --prove-failure

--site defaults to <root>/milosvasic.ru.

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

try:
    from career import model, resolve  # noqa: E402
    from career.catalog import LOCALES  # noqa: E402
except Exception as err:  # noqa: BLE001 -- a broken engine is no difference in a CV
    print(f"UNDETERMINED the career engine does not load: {err!r}")
    sys.exit(2)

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
#: Employers whose name a translation writes in its own script; every other line has the Latin name.
ALIASES = {
    "exp.svord": ("سفورد", "स्वॉर्ड", "スヴォード", "스보드"), "exp.gelato": ("جيلاتو", "जिलेटो", "젤라또"),
    "exp.tehnicom": ("تيهنيكوم", "टेक्निकॉम", "테크니콤"), "exp.deploy": ("डिप्लॉय",),
    "exp.redelf": ("ريد إلف", "रेड एल्फ", "레드 엘프", "红精灵"),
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
    # Only the end of the sentence may follow, so "2026/07" is not read as "2026".
    return re.compile(rf"({_DATE})(?:{_SEP}({_DATE}|{now})|\s*(至今))(?=\s*(?:$|[.。।](?!\d)))")


def as_period(match: re.Match[str]) -> Period:
    end = match[2] or match[3]
    return iso(match[1]), iso(end) if end[0].isdigit() else OPEN


def show(period: Period) -> str:
    return f"{period[0]}..{period[1]}"


class Position:
    def __init__(self, job: dict) -> None:
        self.id = str(job["id"])
        self.company = str(job["company"]).split(" (")[0]
        self.names = [norm(name) for name in (self.company, *ALIASES.get(self.id, ()))]
        self.period: Period = (str(job["start"]), str(job.get("end") or OPEN))


def dated_lines(text: str, lang: str) -> tuple[list[tuple[int, str, Period]], list[str]]:
    """The `- **role — employer** ... · DATES. ...` lines, and those whose dates do not parse.

    The Experience heading is translated, so the section is the one with the most
    periods; a year or a period in another section (education) is no position.
    """
    found, odd = [], []
    pattern = period_re(lang)
    section = 0
    for number, raw in enumerate(text.splitlines(), 1):
        section += raw.startswith("## ")
        line = norm(raw)
        if not raw.startswith("- **"):
            continue
        dot = re.search(r"· ?(?=\d)", line)
        match = pattern.match(line, dot.end()) if dot else None
        if match:
            found.append((section, (number, line, as_period(match))))
        elif dot or re.search(rf"{_DATE}{_SEP}", line):
            odd.append((section, f"{number}: dates not understood: {line[dot.end() if dot else 0:][:60]!r}"))
    main_section = Counter(where for where, _ in found).most_common(1)[0][0] if found else None
    return [x for where, x in found if where == main_section], [x for where, x in odd if where == main_section]


def by_employer(entries: list[tuple[str, str, Period]], positions: list[Position],
                omitted: frozenset | set = frozenset()) -> list[str]:
    """Compare (where, employer text, period) entries with the positions of the same employer."""
    bad = []
    lines: dict[str, list[tuple[str, Period]]] = {p.company: [] for p in positions}
    for where, text, period in entries:
        hits = {p.company for p in positions if any(name in text for name in p.names)}
        if len(hits) == 1:
            lines[hits.pop()].append((where, period))
        else:
            bad.append(f"{where}: {len(hits)} known employers in {text[:60]!r}")
    for company, got in lines.items():
        want = sorted(p.period for p in positions if p.company == company and p.id not in omitted)
        if sorted(period for _, period in got) != want:
            where = ",".join(number for number, _ in got) or "-"
            bad.append(f"{where}: {company} is {[show(p) for _, p in got]}, source {[show(p) for p in want]}")
    return bad


def read(path: Path) -> str:
    try:
        return path.read_text(encoding="utf-8")
    except OSError as err:
        raise Undetermined(f"{path}: {err.strerror}") from None


def cv_path(root: Path, lang: str) -> Path:
    return root / ("_content" if lang == "en" else f"_content_{lang}") / "docs/cv.md"


def check_markdown(path: Path, lang: str, positions: list[Position]) -> list[str]:
    text = read(path)
    found, bad = dated_lines(text, lang)
    # A dated line of a known employer outside the Experience section is a stray copy.
    numbers = {number for number, _, _ in found} | {int(message.split(":")[0]) for message in bad}
    for number, raw in enumerate(text.splitlines(), 1):
        line = norm(raw)
        if number not in numbers and raw.startswith("- **") and re.search(rf"{_DATE}{_SEP}", line) \
                and any(name in line.split("**")[1] for p in positions for name in p.names):
            bad.append(f"{number}: dates of an employer outside the position list: {line[:60]!r}")
    # The employer stands in the bold head; a description may name another one.
    return bad + by_employer([(str(n), line.split("**")[1], period) for n, line, period in found], positions)


def script_rows(path: Path) -> list[tuple]:
    """The experience rows a CV script prints: its POSITIONS list, completed from profile.yaml by cv_android/positions.py."""
    tree = ast.parse(read(path))
    stores = [n for n in ast.walk(tree) if isinstance(n, ast.Name) and n.id == "POSITIONS" and isinstance(n.ctx, ast.Store)]
    values = [n.value for n in tree.body if isinstance(n, ast.Assign) and n.targets == stores]
    changed = [n for n in ast.walk(tree) if isinstance(n, (ast.Attribute, ast.Subscript))
               and isinstance(n.value, ast.Name) and n.value.id == "POSITIONS"]
    if changed or len(values) != 1 or not isinstance(values[0], ast.List):
        raise Undetermined(f"{path}: POSITIONS is not one plain list")
    # What the CV prints is EXPERIENCE: it must be exactly that list, completed once, and never touched afterwards.
    exp_stores = [n for n in ast.walk(tree) if isinstance(n, ast.Name) and n.id == "EXPERIENCE" and isinstance(n.ctx, ast.Store)]
    exp_values = [n.value for n in tree.body if isinstance(n, ast.Assign) and n.targets == exp_stores[:1]]
    exp_uses = [n for n in ast.walk(tree) if isinstance(n, (ast.Attribute, ast.Subscript))
                and isinstance(n.value, ast.Name) and n.value.id == "EXPERIENCE"]
    if len(exp_stores) != 1 or exp_uses or len(exp_values) != 1 or ast.dump(exp_values[0]) != ast.dump(
            ast.parse("positions.experience(POSITIONS)", mode="eval").body):
        raise Undetermined(f"{path}: EXPERIENCE is not one plain `positions.experience(POSITIONS)`")
    sys.path.insert(0, str(REPO / "_tools/cv_android"))
    import positions
    try:  # the script sits at <root>/_tools/cv_android/
        return positions.experience([ast.literal_eval(item) for item in values[0].elts],
                                    path.parents[2] / "_content/career/profile.yaml")
    except (ValueError, KeyError) as err:
        raise Undetermined(f"{path}: POSITIONS: {err}") from err


def script_entries(path: Path) -> list[tuple[str, str, Period]]:
    """(line, employer, period) of each dated row of a CV script."""
    out = []
    for number, row in enumerate(script_rows(path), 1):
        employer, dates = norm(row[1]), norm(row[3])
        if dates != UNDATED:
            match = period_re("en").fullmatch(dates)
            out.append((str(number), employer, as_period(match) if match else (dates, "?")))
    return out


def check_readme(text: str, positions: list[Position]) -> list[str]:
    """The `- Employer - place, from MM/YYYY[ until MM/YYYY], role` lines."""
    entries, bad = [], []
    for number, line in enumerate(text.splitlines(), 1):
        line = norm(line)
        match = re.match(rf"- (.*?), from ({_DATE})(?: until ({_DATE}))?,", line)
        if match:
            entries.append((str(number), match[1].split(" - ")[0], (iso(match[2]), iso(match[3]) if match[3] else OPEN)))
        rest = line[match.end():] if match else line
        if line.startswith("- ") and re.search(r"(?<!\d)(?:19|20)\d\d(?!\d)", rest) and any(n in line for p in positions for n in p.names):
            bad.append(f"{number}: dates not understood: {rest[:60]!r}")
    return bad + by_employer(entries, positions)


def check_page(path: Path, jobs: list[dict]) -> list[str]:
    """Employer, role and period of every job, and the timeline's start years, as the engine writes them."""
    page = html.unescape(read(path))
    want = [(job["company"], f"{job['role']} — {job['period']}") for job in jobs]
    got = re.findall(r'<h3 class="mv-area-exp__company">(.*?)</h3>\s*<p class="mv-area-exp__role">(.*?)</p>', page)
    bad = [f"page only {x}" for x in got if x not in want] + [f"source only {x}" for x in want if x not in got]
    if got != want and not bad:
        bad.append("the jobs stand in another order or occur twice")
    events = re.findall(
        r'<span class="mv-area-timeline__event">(.*?)</span>\s*<span class="mv-area-timeline__year">(.*?)</span>', page)
    want_events = [(f"{job['company']} — {job['role']}", re.findall(r"\d{4}", job["period"])[0]) for job in jobs]
    return bad + ([f"timeline {events}, source {want_events}"] if events != want_events else [])


def pdf_text(path: Path) -> str:
    if not shutil.which("pdftotext"):
        raise Undetermined("pdftotext is not installed")
    if not path.is_file():
        raise Undetermined(f"{path}: no such file")
    run = subprocess.run(["pdftotext", "-q", str(path), "-"], capture_output=True, timeout=60)
    if run.returncode != 0:
        raise Undetermined(f"{path}: pdftotext exits {run.returncode}")
    return norm(run.stdout.decode("utf-8", "replace"))


def script_text(path: Path) -> str:
    """The strings of a CV script, without docstrings and REFERENCES, which are not printed; its jobs as printed."""
    tree = ast.parse(read(path))
    unused = {id(n) for top in tree.body if isinstance(top, ast.Assign)
              and getattr(top.targets[0], "id", "") in ("REFERENCES", "POSITIONS") for n in ast.walk(top)}
    unused |= {id(n.value) for n in ast.walk(tree) if isinstance(n, ast.Expr)}
    rows = [cell for row in script_rows(path) for cell in map(str, row)]
    return "\n".join([n.value for n in ast.walk(tree)
                      if isinstance(n, ast.Constant) and isinstance(n.value, str) and id(n) not in unused] + rows)


def check_pdf(path: Path, source_text: str) -> list[str]:
    """The PDF holds every date of its source as often as the source, in the same periods.

    A right-to-left line extracts as `end - start`, so a period counts as an unordered pair.
    """
    date = re.compile(rf"(?<!\d)(?=(?:\d\d/)?(?:19|20)\d\d){_DATE}(?!\d)")
    closed = re.compile(rf"({date.pattern}){_SEP}({date.pattern})")
    pdf, source = pdf_text(path), norm(source_text)
    counts = [Counter(iso(token) for token in date.findall(text)) for text in (pdf, source)]
    pairs = [{tuple(sorted((iso(a), iso(b)))) for a, b in closed.findall(text)} for text in (pdf, source)]
    return [f"{word} {day} ({n}x)" for word, diff in (("missing", counts[1] - counts[0]), ("unexpected", counts[0] - counts[1]))
            for day, n in sorted(diff.items())] \
        + [f"missing {show(p)}" for p in sorted(pairs[1] - pairs[0])] \
        + [f"unexpected {show(p)}" for p in sorted(pairs[0] - pairs[1])]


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
        except Exception as err:  # noqa: BLE001 -- whatever could not be read is no difference
            undet.append(f"{name}: {err if isinstance(err, Undetermined) else repr(err)[:200]}")

    try:
        mdl = model.load_model(root)
        positions = [Position(job) for job in mdl.profile.raw["experience"]]
    except Exception as err:  # noqa: BLE001 -- no source, so nothing can be compared
        return [], [f"profile.yaml: {err!r}"], 0
    if mdl.errors:
        return [], [f"profile.yaml: {error}" for error in mdl.errors], 0
    for lang in LOCALES:
        path = cv_path(root, lang)
        part(str(path.relative_to(root)), lambda: check_markdown(path, lang, positions))
    for rel in SCRIPTS:
        part(rel, lambda: by_employer(script_entries(root / rel), positions, OMITTED.get(rel, set())))
    if site is None:
        return bad, undet, done
    part("site README.md", lambda: check_readme(read(site / "README.md"), positions))
    for name, lang in SRC_COPIES.items():
        part(f"site downloads/src/{name}", lambda: check_markdown(site / "downloads/src" / name, lang, positions))
    for area in mdl.areas:
        area.experience = [*area.experience, *area.page_experience]  # as expertise_pages.generate()
        for lang in LOCALES:
            rel = f"expertise/{area.id}/" + ("" if lang == "en" else f"{lang}/") + "index.html"
            part(f"site {rel}", lambda: check_page(
                site / rel, resolve.resolve(mdl, area.id, lang, root=root)["experience"]))
    pdfs = {f"downloads/Milos_Vasic_CV_{lang.upper()}.pdf": lang for lang in LOCALES}
    pdfs["assets/pdf/Milos_Vasic_CV_EN.pdf"] = "en"
    for rel, lang in pdfs.items():
        # The template of the public CVs prints the "since" year once more.
        part(f"site {rel}", lambda: check_pdf(
            site / rel, f"{read(cv_path(root, lang))}\n{mdl.profile.raw['identity']['since']}"))
    for rel, script in SCRIPT_PDFS.items():
        part(f"site {rel}", lambda: check_pdf(site / rel, script_text(root / script)))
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

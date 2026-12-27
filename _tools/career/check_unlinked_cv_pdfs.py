#!/usr/bin/env python3
"""check_unlinked_cv_pdfs.py -- the two old CV URLs that no page links to.

    /assets/pdf/Milos_Vasic_CV_EN.pdf      serves the current English CV
    /assets/pdf/Milos_Vasic_CV_FULL.pdf    removed, must not exist

Both were printed from the site README in January 2025 and kept serving the old
chronology after every other CV had moved on. Operator decisions 2026-12-27: EN
serves the current CV (_tools/pdf/build-pdfs.sh en copies it there); FULL, which
listed more contact details, is removed.

EN has to be a PDF, hold every employer and date range of the Experience section
of _content/docs/cv.md and none of the old statements, and be byte-identical to
downloads/Milos_Vasic_CV_EN.pdf of the same site. FULL has to be absent, or
answer 404 or 410. _tools/deploy-langs.sh runs this after every deploy.

Usage:
    check_unlinked_cv_pdfs.py --site-dir milosvasic.ru          (or its _site)
    check_unlinked_cv_pdfs.py --base-url https://milosvasic.ru

Exit: 0 all held | 1 a violation | 2 could not determine (never a pass).
"""
from __future__ import annotations

import argparse
import http.client
import re
import shutil
import subprocess
import sys
import tempfile
import urllib.error
import urllib.request
from pathlib import Path

REPO = Path(__file__).resolve().parents[2]
CURRENT = "downloads/Milos_Vasic_CV_EN.pdf"
UNLINKED = "assets/pdf/Milos_Vasic_CV_EN.pdf"
REMOVED = "assets/pdf/Milos_Vasic_CV_FULL.pdf"
# Statements of the January 2025 documents that the current CV contradicts.
OBSOLETE = (
    "Increment Loop",
    "from 03/2020 until 12/2024",
    "from 02/2016 until 02/2020",
    "from 01/2010 until 01/2016",
)
ENTRY = re.compile(r"^- \*\*(?P<head>.+?)\*\*(?P<rest>.*)$")
DATES = re.compile(r"·\s*((?:\d\d/)?\d{4}\s*[-–]\s*(?:Present|(?:\d\d/)?\d{4}))\.")


class Undetermined(Exception):
    """The check could not run; never a pass and never a finding."""


def norm(text: str) -> str:
    """One spelling for dashes and white space, so line wrapping does not matter."""
    return re.sub(r"\s+", " ", re.sub(r"[‐‑–—]", "-", text))


def required_facts(cv_md: str) -> list[tuple[str, str]]:
    """(employer, date range) of every dated entry of the Experience section."""
    try:
        section = cv_md.split("\n## Experience\n", 1)[1].split("\n## ", 1)[0]
    except IndexError:
        raise Undetermined("cv.md has no '## Experience' section") from None
    facts = []
    for line in section.splitlines():
        entry = ENTRY.match(line)
        dates = entry and DATES.search(entry["rest"])
        if dates:
            facts.append((norm(entry["head"].split(" — ")[-1]), norm(dates[1])))
    if len(facts) < 5:
        raise Undetermined(f"only {len(facts)} dated entries parsed from cv.md")
    return facts


def text_violations(text: str, facts: list[tuple[str, str]]) -> list[str]:
    flat = norm(text)
    out = [f"obsolete statement: {s!r}" for s in OBSOLETE if s in flat]
    for employer, dates in facts:
        # The date range has to follow its own employer, not merely occur somewhere.
        if not re.search(re.escape(employer) + r".{0,120}?" + re.escape(dates), flat):
            out.append(f"missing: {employer} · {dates}")
    return out


def pdf_text(data: bytes) -> str:
    if not shutil.which("pdftotext"):
        raise Undetermined("pdftotext is not installed")
    with tempfile.NamedTemporaryFile(suffix=".pdf") as handle:
        handle.write(data)
        handle.flush()
        run = subprocess.run(["pdftotext", "-q", handle.name, "-"], capture_output=True, timeout=60)
    return run.stdout.decode("utf-8", "replace") if run.returncode == 0 else ""


def read(source: str, rel: str, remote: bool) -> bytes | None:
    """The file's bytes, or None when it does not exist."""
    if not remote:
        path = Path(source) / rel
        return path.read_bytes() if path.is_file() else None
    try:
        with urllib.request.urlopen(f"{source.rstrip('/')}/{rel}", timeout=30) as resp:
            return resp.read()
    except urllib.error.HTTPError as err:
        if err.code in (404, 410):
            return None
        raise Undetermined(f"{rel}: HTTP {err.code}") from None
    except (OSError, http.client.HTTPException) as err:
        raise Undetermined(f"{rel}: {err}") from None


def check(source: str, remote: bool, facts: list[tuple[str, str]]) -> list[str]:
    current = read(source, CURRENT, remote)
    if current is None:
        raise Undetermined(f"{CURRENT} not found under {source}")
    bad = []
    data = read(source, UNLINKED, remote)
    if data is None:
        bad.append(f"{UNLINKED}: not found (the URL must keep working)")
    elif not data.startswith(b"%PDF"):
        bad.append(f"{UNLINKED}: not a PDF")
    else:
        bad += [f"{UNLINKED}: {v}" for v in text_violations(pdf_text(data), facts)]
        if data != current:
            bad.append(f"{UNLINKED}: differs from {CURRENT}")
    if read(source, REMOVED, remote) is not None:
        bad.append(f"{REMOVED}: exists (removed by operator decision 2026-12-27)")
    return bad


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Check the two old, unlinked CV URLs.")
    where = ap.add_mutually_exclusive_group(required=True)
    where.add_argument("--site-dir")
    where.add_argument("--base-url")
    args = ap.parse_args(argv)
    try:
        facts = required_facts((REPO / "_content/docs/cv.md").read_text(encoding="utf-8"))
        bad = check(args.site_dir or args.base_url, bool(args.base_url), facts)
    except (Undetermined, OSError, subprocess.TimeoutExpired) as err:
        print(f"UNDETERMINED: {err}", file=sys.stderr)
        return 2
    for line in bad:
        print(f"FAIL {line}")
    if not bad:
        print(f"PASS {UNLINKED}: {len(facts)} dated employers, identical to {CURRENT}")
        print(f"PASS {REMOVED}: absent")
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main())

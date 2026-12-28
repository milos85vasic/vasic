#!/usr/bin/env python3
"""cv_md.py -- the position lines of every cv.md, generated from one source (VSC-537, slice S2).

    _content/career/profile.yaml     employer, web address, dates, tech
    _content/career/locales/*.yaml   translated role, employer and place
    _content/career/cv/<lang>.yaml   the CV description, and how the language writes a line and a date

A cv/<lang>.yaml entry holds only what differs from the first two: `text` always,
and `role`, `company`, `url`, `place`, `tech` when the CV words them differently.
Without such an entry, changing a date, role or place in the source changes every
CV. The format keys (line, month, year, range, present, tech_label, tech_sep) can
also be set on one entry; those are existing irregular lines, kept as they are.
The order of cv/en.yaml is the order in every language.

Usage:
    cv_md.py [--root DIR] [--lang LANG]            compare the cv.md files with the source
    cv_md.py [--root DIR] [--lang LANG] --write    rewrite their position lines

Exit: 0 equal (or written) | 1 a cv.md differs | 2 could not determine (never a pass).
"""
from __future__ import annotations

import argparse
import sys
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # -> _tools

from career import check_positions as cp  # noqa: E402
from career import model  # noqa: E402
from career.catalog import LOCALES, load_locale  # noqa: E402

FORMAT_KEYS = {"line", "month", "year", "range", "present", "tech_label", "tech_sep"}
TEXT_KEYS = {"role", "company", "url", "place", "text", "tech"}
DATA = "_content/career/cv"


def load_cv(root: Path, lang: str, job_ids: set[str]) -> dict:
    path = root / DATA / f"{lang}.yaml"
    data = yaml.safe_load(cp.read(path))
    problems = []
    if not isinstance(data, dict) or data.get("schema") != "career.cv.v1" or data.get("lang") != lang:
        raise cp.Undetermined(f"{path}: not a career.cv.v1 file for {lang}")
    missing = FORMAT_KEYS - set(data)
    if missing:
        problems.append(f"missing {sorted(missing)}")
    entries = data.get("positions") or {}
    if set(entries) != job_ids:
        problems.append(f"positions differ from profile.yaml: {sorted(set(entries) ^ job_ids)}")
    for pid, entry in entries.items():
        unknown = set(entry) - FORMAT_KEYS - TEXT_KEYS
        if unknown or not entry.get("text"):
            problems.append(f"{pid}: unknown keys {sorted(unknown)} or no text")
    if problems:
        raise cp.Undetermined(f"{path}: " + "; ".join(problems))
    return data


def written_date(value: str, style: dict, digits: str) -> str:
    year, _, month = value.partition("-")
    text = style["month"].format(y=year, m=int(month), mm=month) if month else style["year"].format(y=year)
    return text.translate(str.maketrans("0123456789", digits))


def render(root: Path, mdl: model.Model, lang: str) -> list[str]:
    """The position lines of one language, in the order of cv/en.yaml."""
    jobs = {str(job["id"]): job for job in mdl.profile.raw["experience"]}
    data = load_cv(root, lang, set(jobs))
    bundle = load_locale(lang, root)
    lines = []
    for pid in load_cv(root, "en", set(jobs))["positions"]:
        job, entry = jobs[pid], data["positions"][pid]
        style = {**{key: data[key] for key in FORMAT_KEYS}, **entry}
        digits = str(data.get("digits") or "0123456789")
        start = written_date(str(job["start"]), style, digits)
        end = written_date(str(job["end"]), style, digits) if job.get("end") else style["present"]
        address = str(job.get("url") or "").removeprefix("https://").rstrip("/")
        fields = {
            "role": bundle.t(str(job.get("role_i18n") or ""), job["role"]),
            "company": bundle.t(str(job.get("company_i18n") or ""), job["company"]),
            "url": f" ({address})" if address else "",
            "place": bundle.t(str(job.get("location_i18n") or ""), job["location"]),
            "tech": style["tech_sep"].join(map(str, job["tech"])),
            **{key: value for key, value in entry.items() if key in TEXT_KEYS},
        }
        lines.append(style["line"].format(
            dates=style["range"].format(start=start, end=end), tech_label=style["tech_label"], **fields))
    return lines


def splice(text: str, lang: str, lines: list[str]) -> str:
    """`text` with its position lines replaced; nothing else changes."""
    found, _ = cp.dated_lines(text, lang)
    numbers = [number for number, _, _ in found]
    if not numbers or numbers != list(range(numbers[0], numbers[-1] + 1)):
        raise cp.Undetermined(f"the position lines of the {lang} CV are not one block: {numbers}")
    old = text.split("\n")
    return "\n".join(old[:numbers[0] - 1] + lines + old[numbers[-1]:])


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Generate or check the position lines of every cv.md.")
    ap.add_argument("--root", type=Path, default=cp.REPO)
    ap.add_argument("--lang", choices=LOCALES)
    ap.add_argument("--write", action="store_true")
    args = ap.parse_args(argv)
    bad = undet = 0
    for lang in [args.lang] if args.lang else LOCALES:
        path = cp.cv_path(args.root, lang)
        try:
            before = cp.read(path)
            after = splice(before, lang, render(args.root, model.load_model(args.root), lang))
        except (cp.Undetermined, model.CareerModelError, KeyError, ValueError, yaml.YAMLError) as err:
            print(f"UNDETERMINED {lang}: {err!r}")
            undet += 1
            continue
        if after == before:
            continue
        if args.write:
            path.write_text(after, encoding="utf-8")
            print(f"written {path}")
            continue
        bad += 1
        pairs = zip(before.split("\n"), after.split("\n"))
        for number, (old, new) in enumerate(pairs, 1):
            if old != new:
                print(f"FAIL {path}:{number}\n  file:   {old}\n  source: {new}")
    print(f"cv_md: {bad} files differ, {undet} undetermined")
    return 1 if bad else 2 if undet else 0


if __name__ == "__main__":
    sys.exit(main())

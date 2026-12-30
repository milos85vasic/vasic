#!/usr/bin/env python3
"""cv_md.py -- the position lines of every cv.md, generated from one source (VSC-537, slice S2).

    _content/career/profile.yaml     employer, web address, dates, tech
    _content/career/locales/*.yaml   translated role, employer and place
    _content/career/cv/<lang>.yaml   the CV description, and how the language writes a line and a date

A cv/<lang>.yaml entry holds only what differs from the first two: `text` always,
and `role`, `company`, `url`, `place`, `tech` when the CV words them differently.
For each of these, `replaces` holds the checksum of the source value it stands for.
When that value changes, the entry is reported: update the wording (or remove it to
use the source) and set the checksum that the message prints.

The format keys (line, month, year, range, present, tech_label, tech_sep) can also be
set on one entry; those are existing irregular lines, kept as they are. `open` is the
whole date text of a current job. The order of cv/en.yaml is the order everywhere.

Usage:
    cv_md.py [--root DIR] [--lang LANG]            compare the cv.md files with the source
    cv_md.py [--root DIR] [--lang LANG] --write    rewrite them; nothing is written when one
                                                   language cannot be determined

Exit: 0 equal (or written) | 1 a cv.md or a replaced value differs | 2 could not determine (never a pass).
"""
from __future__ import annotations

import argparse
import hashlib
import sys
from pathlib import Path

import yaml

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))  # -> _tools

from career import check_positions as cp  # noqa: E402
from career import model  # noqa: E402
from career.catalog import LOCALES, load_locale  # noqa: E402

FORMAT_KEYS = {"line", "month", "year", "range", "present", "tech_label", "tech_sep"}
REPLACING = {"role", "company", "url", "place", "tech"}
ENTRY_KEYS = FORMAT_KEYS | REPLACING | {"text", "open", "replaces"}
DATA = "_content/career/cv"


def checksum(value: str) -> str:
    return hashlib.sha256(value.encode("utf-8")).hexdigest()[:8]


def one_line(value: object, empty_ok: bool = False) -> bool:
    return isinstance(value, str) and (value.splitlines() == [value] or (empty_ok and value == ""))


def load_cv(root: Path, lang: str, job_ids: set[str]) -> dict:
    path = root / DATA / f"{lang}.yaml"
    data = yaml.safe_load(cp.read(path))
    if not isinstance(data, dict) or data.get("schema") != "career.cv.v1" or data.get("lang") != lang:
        raise cp.Undetermined(f"{path}: not a career.cv.v1 file for {lang}")
    problems = [f"{key}: missing or not one line" for key in sorted(FORMAT_KEYS) if not one_line(data.get(key))]
    entries = data.get("positions")
    if not isinstance(entries, dict) or set(entries) != job_ids:
        raise cp.Undetermined(f"{path}: positions differ from profile.yaml: {sorted(set(entries or ()) ^ job_ids)}")
    for pid, entry in entries.items():
        if not isinstance(entry, dict) or "text" not in entry:
            problems.append(f"{pid}: no text")
            continue
        problems += [f"{pid}.{key}: unknown key" for key in sorted(set(entry) - ENTRY_KEYS)]
        problems += [f"{pid}.{key}: empty or not one line" for key, value in entry.items()
                     if key != "replaces" and not one_line(value, empty_ok=key == "url")]
        if set(entry.get("replaces") or ()) != set(entry) & REPLACING:
            problems.append(f"{pid}.replaces: needs a checksum for each of {sorted(set(entry) & REPLACING)}")
    if problems:
        raise cp.Undetermined(f"{path}: " + "; ".join(problems))
    return data


def written_date(value: str, style: dict, digits: str) -> str:
    year, _, month = value.partition("-")
    text = style["month"].format(y=year, m=int(month), mm=month) if month else style["year"].format(y=year)
    return text.translate(str.maketrans("0123456789", digits))


def render(root: Path, mdl: model.Model, lang: str) -> tuple[list[str], list[str]]:
    """The position lines of one language in the order of cv/en.yaml, and the replaced values that changed."""
    jobs = {str(job["id"]): job for job in mdl.profile.raw["experience"]}
    data = load_cv(root, lang, set(jobs))
    bundle = load_locale(lang, root)
    lines, stale = [], []
    for pid in load_cv(root, "en", set(jobs))["positions"]:
        job, entry = jobs[pid], data["positions"][pid]
        style = {**{key: data[key] for key in FORMAT_KEYS}, **entry}
        digits = str(data.get("digits") or "0123456789")
        start = written_date(str(job["start"]), style, digits)
        end = written_date(str(job["end"]), style, digits) if job.get("end") else style["present"]
        address = str(job.get("url") or "").removeprefix("https://").rstrip("/")
        source = {
            "role": bundle.t(str(job.get("role_i18n") or ""), job["role"]),
            "company": bundle.t(str(job.get("company_i18n") or ""), job["company"]),
            "url": f" ({address})" if address else "",
            "place": bundle.t(str(job.get("location_i18n") or ""), job["location"]),
            "tech": style["tech_sep"].join(map(str, job["tech"])),
        }
        for key in sorted(set(entry) & REPLACING):
            if str(entry["replaces"][key]) != checksum(source[key]):
                stale.append(f"{pid}.{key}: the source is now {source[key]!r}, the CV keeps {entry[key]!r}; "
                             f"after a decision set replaces.{key} to '{checksum(source[key])}'")
        dates = style["range"].format(start=start, end=end)
        if not job.get("end") and "open" in entry:
            dates = entry["open"].format(start=start)
        lines.append(style["line"].format(dates=dates, **{**source, "tech_label": style["tech_label"], "text": entry["text"],
                                                          **{key: entry[key] for key in set(entry) & REPLACING}}))
    return lines, stale


def splice(text: str, lang: str, lines: list[str]) -> str:
    """`text` with its position lines replaced; nothing else changes."""
    if text.splitlines() != text.removesuffix("\n").split("\n"):
        raise cp.Undetermined(f"the {lang} CV holds an unusual line break")
    found, odd = cp.dated_lines(text, lang)
    if odd:
        raise cp.Undetermined(f"position lines of the {lang} CV are not understood: {odd}")
    numbers = [number for number, _, _ in found]
    if not numbers or numbers != list(range(numbers[0], numbers[-1] + 1)):
        raise cp.Undetermined(f"the position lines of the {lang} CV are not one block: {numbers}")
    old = text.split("\n")
    return "\n".join(old[:numbers[0] - 1] + lines + old[numbers[-1]:])


def read_back(text: str, lang: str, mdl: model.Model, order: list[str]) -> None:
    """The finished file has to read as the source's periods, in order, before it is written."""
    source = {p.id: p.period for p in map(cp.Position, mdl.profile.raw["experience"])}
    found, odd = cp.dated_lines(text, lang)
    got, want = [period for _, _, period in found], [source[pid] for pid in order]
    if odd or got != want:
        raise cp.Undetermined(f"the new lines of the {lang} CV do not read back as the source: "
                              f"{odd or [f'{cp.show(a)} for {cp.show(b)}' for a, b in zip(got, want) if a != b]}")


def main(argv: list[str] | None = None) -> int:
    ap = argparse.ArgumentParser(description="Generate or check the position lines of every cv.md.")
    ap.add_argument("--root", type=Path, default=cp.REPO)
    ap.add_argument("--lang", choices=LOCALES)
    ap.add_argument("--write", action="store_true")
    args = ap.parse_args(argv)
    bad = undet = 0
    changed: dict[Path, str] = {}
    for lang in [args.lang] if args.lang else LOCALES:
        path = cp.cv_path(args.root, lang)
        try:
            mdl = model.load_model(args.root)
            if mdl.errors:
                raise cp.Undetermined(f"profile.yaml: {mdl.errors}")
            before = cp.read(path)
            lines, stale = render(args.root, mdl, lang)
            after = splice(before, lang, lines)
            job_ids = {str(job["id"]) for job in mdl.profile.raw["experience"]}
            read_back(after, lang, mdl, list(load_cv(args.root, "en", job_ids)["positions"]))
        except Exception as err:  # noqa: BLE001 -- whatever could not be read is no difference
            print(f"UNDETERMINED {lang}: {err if isinstance(err, cp.Undetermined) else repr(err)[:300]}")
            undet += 1
            continue
        for message in stale:
            print(f"FAIL {DATA}/{lang}.yaml: {message}")
        bad += len(stale)
        if after != before:
            changed[path] = after
            if not args.write:
                bad += 1
                for number, (old, new) in enumerate(zip(before.split("\n"), after.split("\n")), 1):
                    if old != new:
                        print(f"FAIL {path}:{number}\n  file:   {old}\n  source: {new}")
    if args.write and not undet:
        for path, after in changed.items():
            try:
                path.write_text(after, encoding="utf-8")
                print(f"written {path}")
            except OSError as err:
                print(f"UNDETERMINED {path}: not written: {err.strerror}")
                undet += 1
    elif args.write:
        print("nothing written")
    print(f"cv_md: {bad} differences, {undet} undetermined")
    return 1 if bad else 2 if undet else 0


if __name__ == "__main__":
    sys.exit(main())

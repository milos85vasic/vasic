"""The experience rows of the two standalone CV scripts, derived from _content/career/profile.yaml (VSC-537, S3).

A script lists its positions as `POSITIONS`: one `(id, ...prose)` tuple per job, in print order, holding only the
words that are the script's own (a summary, bullets, a tech list). Role, employer, place and period come from
the profile, so a changed date or title there reaches both PDFs without an edit here. A tuple whose id is None
is a complete row for something that is not a job of the profile (an undated entry such as open-source work).
"""
from __future__ import annotations

from pathlib import Path

import yaml

PROFILE = Path(__file__).resolve().parents[2] / "_content/career/profile.yaml"
PRESENT = "Present"


def written(value: str) -> str:
    """`2023-09` -> `09/2023`; a year alone stays as it is."""
    year, _, month = str(value).partition("-")
    return f"{month}/{year}" if month else year


def period(job: dict) -> str:
    return f"{written(job['start'])} - {written(job['end']) if job.get('end') else PRESENT}"


def experience(positions: list[tuple], profile: Path = PROFILE) -> list[tuple]:
    """(role, employer, place, period, *prose) per entry; an unknown id is an error, never a guess."""
    jobs = {str(job["id"]): job for job in yaml.safe_load(profile.read_text(encoding="utf-8"))["experience"]}
    rows = []
    for entry in positions:
        if entry[0] is None:
            rows.append(tuple(entry[1:]))
            continue
        if entry[0] not in jobs:
            raise KeyError(f"{entry[0]} is not an experience id of {profile.name}")
        job = jobs[entry[0]]
        rows.append((job["role"], job["company"], job["location"], period(job), *entry[1:]))
    return rows

"""Per-posting cover letter: company, role and send date substituted into the fixed per-language template (JSK-T160).

FR-029 / FR-102 (job_seeker): no generated prose.  The letter is the same resolved cover the matrix builds; the only change is the
subject line, which the locale's own ``tmpl.cl.subject`` template already provides a slot for, filled with ``<role> — <company>``,
and the printed date, which is the send date.  Nothing is translated or invented here, so all 15 locales work unchanged.

The result is installed into a template SET (a copy of a full build, with its ``manifest.json``) that job_seeker reads through
``JOBSEEKER_TEMPLATE_DIR``.  The manifest entry for that one cover then declares ``company``, ``role`` and ``cover_date``, which
job_seeker compares with the confirmed posting and the day of the live approval.  Fail closed: every refusal leaves the set exactly
as it was.  rc 0 installed, 1 a gate refused the rendered letter, 2 cannot proceed (bad input, foreign set, unsafe location,
missing tool).
"""
from __future__ import annotations

import json
import os
import re
import shutil
import tempfile
import unicodedata
from datetime import datetime, timezone
from pathlib import Path

from career import buildlib, extract_gates, gates, overlay as overlay_mod, resolve
from career import render as render_pkg
from career.model import load_model

REPO = Path(__file__).resolve().parents[2]
MAX_LEN = 200  # mirrors job_seeker templates.SlotValues.Validate
_DATE = re.compile(r"^\d{4}-\d{2}-\d{2}$")
_RESERVED = re.compile(extract_gates.RESERVED_PATTERN)


class CoverError(Exception):
    """Cannot proceed (rc 2)."""


class GateRefusal(Exception):
    """The rendered letter failed a gate (rc 1)."""


def validate_slots(company: str, role: str, date: str) -> int:
    """The same rules as job_seeker ``SlotValues.Validate``; returns the send date as a UTC-midnight epoch."""
    for what, s in (("company", company), ("role", role)):
        if (not s.strip() or len(s) > MAX_LEN or any(unicodedata.category(c) == "Cc" for c in s)
                or _RESERVED.search(s)):
            raise CoverError(f"{what} is empty, over {MAX_LEN} characters, has control characters or looks like a placeholder")
    if not _DATE.match(date):
        raise CoverError("date must be YYYY-MM-DD")
    try:
        d = datetime.strptime(date, "%Y-%m-%d").replace(tzinfo=timezone.utc)
    except ValueError:
        raise CoverError("date is not a calendar date") from None
    return int(d.timestamp())


def _norm(s: str) -> str:
    return " ".join(unicodedata.normalize("NFKC", s).casefold().split())


def _whole(s: str) -> "re.Pattern[str]":
    """The normalised value as a whole-token match: "Go" is not found inside "Google"; non-word edges (e.g. "C++") still match."""
    return re.compile(r"(?<!\w)" + re.escape(_norm(s)) + r"(?!\w)")


def check_letter(text: str, company: str, role: str) -> list[str]:
    """Problems in the extracted text of the finished letter, empty when clean (ids only, no content)."""
    t = _norm(gates._strip_bidi_controls(text))
    out = []
    n = len(_whole(company).findall(t))
    if n != 1:
        out.append(f"company appears {n} times in the letter, expected exactly 1")
    if not _whole(role).search(t):
        out.append("role does not appear in the letter")
    out += extract_gates.check_placeholder_leak(t)
    return out


def _safe_set(setdir: Path) -> Path:
    d = setdir.resolve()
    if d == REPO or REPO in d.parents:
        if d == overlay_mod.CACHE_DIR.resolve() or overlay_mod.CACHE_DIR.resolve() in d.parents:
            raise CoverError("refusing the career build directory: a per-posting cover is outside the generic 300-file set; "
                             "copy the built set to a private directory outside the checkout and point --set there")
        priv = overlay_mod.private_dir()
        if not (priv is not None and (d == priv.resolve() or priv.resolve() in d.parents)):
            raise CoverError("refusing a set inside the repository checkout: it must live outside it")
    elif overlay_mod.load_overlay() is not None:
        overlay_mod.assert_safe_outdir(d, overlay_mod.private_dir())
    return d


def render_for_posting(setdir: Path, area: str, lang: str, company: str, role: str, date: str) -> dict:
    epoch = validate_slots(company, role, date)
    d = _safe_set(Path(setdir))
    mpath = d / buildlib.MANIFEST_NAME
    stem = buildlib.stem(area, "cover", lang)
    pdf_name = f"{stem}.pdf"
    model = load_model()
    try:
        doc = resolve.resolve(model, area, lang, kind="cover", epoch=epoch, overlay=overlay_mod.load_overlay(),
                              posting=(company, role))
    except (KeyError, ValueError, OSError) as exc:
        raise CoverError(f"cannot resolve {area}/{lang}: {exc}") from None
    # The lock comes first: the manifest is read, changed and replaced inside it, so two runs (or a build) cannot save a stale copy
    # over each other's entry.
    with buildlib.build_lock(d):
        try:
            man = json.loads(mpath.read_text(encoding="utf-8"))
        except (OSError, ValueError):
            raise CoverError(f"{mpath} is missing or unreadable: build the set first") from None
        if man.get("schema") != buildlib.MANIFEST_SCHEMA or not isinstance(man.get("files"), dict):
            raise CoverError("unsupported manifest")
        if man.get("overlay_sha", "") != overlay_mod.overlay_sha():
            raise CoverError("the set was built from a different overlay than the one in force: rebuild it")
        if pdf_name not in man["files"]:
            raise CoverError(f"{pdf_name} is not in the set")
        with tempfile.TemporaryDirectory(prefix=".cover-", dir=d) as tmp:
            tmp = Path(tmp)
            try:
                paths = render_pkg.build(doc, tmp, stem, epoch=epoch)
            except Exception as exc:  # noqa: BLE001 -- a render failure is a result
                if exc.__class__.__name__ == "FontMissing":
                    raise CoverError(f"cannot determine: {exc}") from None
                raise GateRefusal(f"render failed: {str(exc)[-400:]}") from None
            contacts = [c["label"] for c in doc["identity"].get("contact", []) if c.get("label")]
            rc, msg = gates.validate_pdf(paths["pdf"], "cover", lang, buildlib.key_phrases(doc), contacts)
            if rc == 2:
                raise CoverError(msg)
            if rc != 0:
                raise GateRefusal(msg)
            text = gates._extract(paths["pdf"])
            if text is None:
                raise CoverError("could not extract the letter text")
            problems = check_letter(text, company, role)
            if problems:
                raise GateRefusal("; ".join(problems))
            for p in paths.values():
                if p.name in man["files"]:  # the source (.tex/.html) is listed too
                    man["files"][p.name].update(sha256=buildlib.sha256_file(p), bytes=p.stat().st_size)
            man["files"][pdf_name].update(cover_date=buildlib.cover_date(epoch), company=company, role=role, gate="pass")
            # Everything that can fail for lack of space or permission happens BEFORE the first file moves: the new manifest is
            # written and synced to a temp file first, then the files are moved, then the manifest is replaced last.  A reader
            # between the last two steps sees a hash mismatch (refused), never a wrong letter.
            newm = d / f".{buildlib.MANIFEST_NAME}.{os.getpid()}.tmp"
            try:
                with open(newm, "w", encoding="utf-8") as fh:
                    fh.write(json.dumps(man, ensure_ascii=False, sort_keys=True, indent=1) + "\n")
                    fh.flush()
                    os.fsync(fh.fileno())
                for p in paths.values():
                    os.replace(p, d / p.name)
                os.replace(newm, mpath)
            finally:
                newm.unlink(missing_ok=True)
    return {"pdf": pdf_name, "sha256": man["files"][pdf_name]["sha256"]}

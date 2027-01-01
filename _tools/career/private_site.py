"""Where the vault tests find the operator-private milosvasic.ru files (console layout/page, vault.js, vault-console.js).

Those files are git-ignored in the public ``milosvasic.ru`` submodule by design and live in the private submodule
``submodules/_private`` (docs/governance/MILOSVASIC-RU-PRIVATE-VAULT-2026-11-25.md), which mirrors the site layout.
``resolve`` looks in ``submodules/_private`` first and then in ``milosvasic.ru``; nothing is ever copied or written
into either tree.  When neither holds a file the caller must SKIP with ``missing_reason`` -- a skip is not a pass.
The JavaScript twin is ``private_site.js`` (same order).
"""
from __future__ import annotations

from pathlib import Path
from typing import Optional

REPO = Path(__file__).resolve().parents[2]
ROOTS = (REPO / "submodules" / "_private", REPO / "milosvasic.ru")


def resolve(rel: str) -> Optional[Path]:
    for root in ROOTS:
        if (root / rel).is_file():
            return root / rel
    return None


def missing(*rels: str) -> list:
    return [r for r in rels if resolve(r) is None]


def missing_reason(*rels: str) -> str:
    return ("operator-private site file(s) " + ", ".join(missing(*rels)) + " absent from submodules/_private and "
            "milosvasic.ru (git-ignored there by design) -- the proof CANNOT run: skipped, NOT a pass")

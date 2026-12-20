#!/usr/bin/env python3
"""Splice a translated Experience section body into _content_<lang>/docs/cv.md.

Usage:
  splice-cv-experience.py extract <_content/docs/cv.md> <out-fragment.md>
  splice-cv-experience.py splice  <_content_<lang>/docs/cv.md> <translated-fragment.md>

The Experience section is the 5th H2 of the CV (Summary, Core competencies,
Selected projects, Languages & tools, Experience, Publications, Education); it
is located by position because the H2 text is localized. `extract` writes the
section BODY (without the H2 line); `splice` replaces the localized file's
section body in place, keeping its localized H2 heading. Exits non-zero (never a
silent pass) when the structure is not the expected 7 H2 sections.
"""
import re, sys

def h2_positions(lines):
    return [i for i, l in enumerate(lines) if l.startswith("## ")]

def bounds(lines):
    h = h2_positions(lines)
    if len(h) != 7:
        sys.exit("FATAL: expected 7 H2 sections, found %d" % len(h))
    return h[4], h[5]  # Experience heading idx, next heading idx

def main():
    if len(sys.argv) != 4 or sys.argv[1] not in ("extract", "splice"):
        sys.exit(__doc__)
    mode, cv, frag = sys.argv[1:]
    lines = open(cv, encoding="utf-8").read().split("\n")
    a, b = bounds(lines)
    if mode == "extract":
        body = "\n".join(lines[a + 1:b]).strip("\n") + "\n"
        open(frag, "w", encoding="utf-8").write(body)
        return
    body = open(frag, encoding="utf-8").read().strip("\n").split("\n")
    out = lines[:a + 1] + [""] + body + [""] + lines[b:]
    open(cv, "w", encoding="utf-8").write("\n".join(out))

main()

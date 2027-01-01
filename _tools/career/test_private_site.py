#!/usr/bin/env python3
"""private_site: the lookup order the browser / cross-language vault tests rely on (private submodule first)."""
from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from career import private_site  # noqa: E402


class Resolve(unittest.TestCase):
    def _roots(self):
        d = tempfile.TemporaryDirectory()
        self.addCleanup(d.cleanup)
        priv, pub = Path(d.name) / "priv", Path(d.name) / "pub"
        priv.mkdir(); pub.mkdir()
        return priv, pub

    def test_private_copy_wins_over_public(self):
        priv, pub = self._roots()
        for root in (priv, pub):
            (root / "assets").mkdir(); (root / "assets" / "a.js").write_text(root.name)
        with mock.patch.object(private_site, "ROOTS", (priv, pub)):
            self.assertEqual(private_site.resolve("assets/a.js"), priv / "assets" / "a.js")

    def test_public_used_when_private_lacks_the_file(self):
        priv, pub = self._roots()
        (pub / "b.html").write_text("x")
        with mock.patch.object(private_site, "ROOTS", (priv, pub)):
            self.assertEqual(private_site.resolve("b.html"), pub / "b.html")

    def test_absent_everywhere_is_none_and_reason_names_the_file_and_says_not_a_pass(self):
        priv, pub = self._roots()
        with mock.patch.object(private_site, "ROOTS", (priv, pub)):
            self.assertIsNone(private_site.resolve("nope.js"))
            self.assertEqual(private_site.missing("nope.js"), ["nope.js"])
            reason = private_site.missing_reason("nope.js")
        self.assertIn("nope.js", reason)
        self.assertIn("NOT a pass", reason)

    def test_directory_is_not_a_file(self):
        priv, pub = self._roots()
        (priv / "adir").mkdir()
        with mock.patch.object(private_site, "ROOTS", (priv, pub)):
            self.assertIsNone(private_site.resolve("adir"))


if __name__ == "__main__":
    unittest.main()

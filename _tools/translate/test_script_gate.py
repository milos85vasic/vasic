#!/usr/bin/env python3
"""Regression + paired mutation for review_translation.target_script_ok on key/value slices.
Fixtures are a real delta slice (code.apply_kind.* / code.circuit.*) from job_seeker main catalogues."""
import json, os, sys, unittest
HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, ".."))
import review_translation as rt
D = os.path.join(HERE, "testdata")
rd = lambda n: open(os.path.join(D, n), encoding="utf-8").read()

class Gate(unittest.TestCase):
    def test_translated_slice_passes_by_values(self):
        ok, ratio = rt.target_script_ok("ru", rd("delta_slice_ru.json"))
        self.assertTrue(ok, "ratio=%r" % ratio); self.assertGreaterEqual(ratio, 0.9)
    def test_untranslated_latin_values_still_fail(self):  # paired mutation
        ok, ratio = rt.target_script_ok("ru", rd("delta_slice_ru_untranslated.json"))
        self.assertFalse(ok, "ratio=%r" % ratio)
    def test_one_untranslated_value_among_translated_fails(self):
        d = json.loads(rd("delta_slice_ru.json")); k = sorted(d)[0]
        d[k] = "This label was never translated into the target language at all"
        ok, _ = rt.target_script_ok("ru", json.dumps(d, ensure_ascii=False))
        self.assertFalse(ok)
    def test_whole_document_mode_unchanged(self):
        self.assertEqual(rt.target_script_ok("ru", "Привет мир abc"), (True, 9/12))
        self.assertEqual(rt.target_script_ok("ru", "Hello world"), (False, 0.0))
        self.assertEqual(rt.target_script_ok("de", "Hallo"), (True, None))
        # non-flat / non-string JSON is not a key/value slice -> raw text counting
        self.assertEqual(rt.target_script_ok("ru", '{"a": 1}'), (False, 0.0))
if __name__ == "__main__": unittest.main()

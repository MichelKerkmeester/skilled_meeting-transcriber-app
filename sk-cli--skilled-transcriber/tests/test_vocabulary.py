#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: VOCABULARY SCAN TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Tests for sk-cli--skilled-transcriber/scripts/vocabulary.py on an invented library."""

import json
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path
from unittest import mock

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "scripts"))
sys.path.insert(0, str(ROOT / "tests"))

import vocabulary  # noqa: E402
from stand_in_cli import make_library  # noqa: E402


class ScanTests(unittest.TestCase):
    def test_terms_with_signs_and_times_with_fractions(self):
        with tempfile.TemporaryDirectory() as folder:
            home = Path(folder)
            db = make_library(home / "transcriber.db")
            db.execute("INSERT INTO meetings (id, title, start_time, raw_transcript, formatted_notes) VALUES "
                       "(1, 'Invented', '2026-12-02T09:00:00.250Z', 'we use .NET and C++ here, not xC++ or C++x', '')")
            db.commit()
            db.close()
            (home / "config.json").write_text(json.dumps({"custom_words": []}))
            done = subprocess.run(
                [sys.executable, "-I", str(ROOT / "scripts" / "vocabulary.py"), "scan", "--format", "json",
                 "--term", ".NET", "--term", "C++", "--db", str(home / "transcriber.db"),
                 "--config", str(home / "config.json")], capture_output=True, text=True)
            self.assertEqual(done.returncode, 0, done.stderr)
            found = json.loads(done.stdout)["terms"]
            self.assertEqual({term: data["transcript"] for term, data in found.items()}, {".NET": 1, "C++": 1})

    def test_the_apps_own_folder_is_refused_in_any_spelling(self):
        with tempfile.TemporaryDirectory() as folder:
            support = Path(folder).resolve() / "Made Up"
            support.mkdir()
            (support / "config.json").write_text("{}")
            with mock.patch.object(vocabulary, "SUPPORT_DIR", support):
                for name in ("Made Up", "made up"):
                    # On a disk that tells the two spellings apart the second is another folder.
                    path = support.with_name(name) / "config.json"
                    self.assertEqual(vocabulary.in_support_folder(path), path.exists())
                self.assertFalse(vocabulary.in_support_folder(support.with_name("elsewhere.json")))


if __name__ == "__main__":
    unittest.main()

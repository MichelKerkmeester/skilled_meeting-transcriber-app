#!/usr/bin/env python3
# ───────────────────────────────────────────────────────────────
# COMPONENT: COMMAND LINKER TESTS
# ───────────────────────────────────────────────────────────────
# SPDX-License-Identifier: Apache-2.0

"""Tests for the command linker and the paths the commands name."""

import re
import subprocess
import sys
import tempfile
import unittest
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
SCRIPT = ROOT / "sk-setup--skilled-transcriber/scripts/link_commands.py"
COMMANDS = sorted((ROOT / "commands/transcriber").glob("*.md"))


class LinkTests(unittest.TestCase):
    def setUp(self):
        folder = tempfile.TemporaryDirectory()
        self.addCleanup(folder.cleanup)
        self.target = Path(folder.name).resolve()

    def run_script(self, *args):
        return subprocess.run([sys.executable, "-I", str(SCRIPT), *args, "--target", str(self.target)],
                              capture_output=True, text=True)

    def test_each_runtime_links_every_command_and_a_rerun_is_ok(self):
        for runtime, pattern in (("claude", ".claude/commands/transcriber/*.md"),
                                 ("opencode", ".opencode/commands/transcriber/*.md"), ("pi", ".pi/prompts/*.md")):
            self.assertEqual(self.run_script("--runtime", runtime).returncode, 0)
            self.assertEqual(len(list(self.target.glob(pattern))), len(COMMANDS))
            self.assertNotIn("linked", self.run_script("--runtime", runtime).stdout)
        self.assertEqual(self.run_script("--check").returncode, 0)

    def test_an_existing_file_is_kept(self):
        mine = self.target / ".pi/prompts/transcriber-doctor.md"
        mine.parent.mkdir(parents=True)
        mine.write_text("mine")
        self.assertEqual(self.run_script("--runtime", "pi").returncode, 1)
        self.assertEqual(mine.read_text(), "mine")

    def test_a_commands_folder_that_links_elsewhere_is_left_alone(self):
        other = self.target / "other"
        other.mkdir()
        (self.target / ".opencode").mkdir()
        (self.target / ".opencode/commands").symlink_to(other)
        self.assertEqual(self.run_script("--runtime", "opencode").returncode, 1)
        self.assertEqual(list(other.iterdir()), [])
        self.assertEqual(self.run_script("--check").returncode, 0)

    def test_every_path_a_command_names_exists(self):
        for command in COMMANDS:
            for name in re.findall(r"(?:sk-cli|sk-setup)--skilled-transcriber/[\w./-]*\w|scripts/app\.sh", command.read_text()):
                self.assertTrue((ROOT / name).exists(), f"{command.name}: {name}")


if __name__ == "__main__":
    unittest.main()

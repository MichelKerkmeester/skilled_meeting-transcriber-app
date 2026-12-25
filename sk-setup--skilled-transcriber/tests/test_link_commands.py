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

    def test_every_command_keeps_the_command_contract(self):
        approved = {"PURPOSE", "CONTRACT", "ARGUMENT ROUTING", "INSTRUCTIONS", "EXAMPLES", "RELATED COMMANDS"}
        index = (ROOT / "commands/README.md").read_text()
        names = {command.stem for command in COMMANDS}
        for command in COMMANDS:
            with self.subTest(command=command.name):
                text = command.read_text()
                front = dict(re.findall(r'^([a-z-]+): "?(.*?)"?$', text.split("---")[1], re.M))
                self.assertLessEqual(len(front["description"]), 110)
                self.assertLessEqual(len(front["argument-hint"]), 140)
                self.assertTrue(front["allowed-tools"])
                self.assertEqual("<" in front["argument-hint"], "### MANDATORY INPUT GATE" in text)
                heads = re.findall(r"^## (\d+)\. (.+)$", text, re.M)
                self.assertEqual([int(number) for number, _ in heads], list(range(1, len(heads) + 1)))
                self.assertLessEqual({title for _, title in heads}, approved)
                steps = [int(number) for number in re.findall(r"^### Step (\d+): ", text, re.M)]
                self.assertEqual(steps, list(range(1, len(steps) + 1)))
                self.assertIn("STATUS=OK", text)
                self.assertIn("STATUS=FAIL", text)
                self.assertLessEqual(set(re.findall(r"/transcriber:([a-z-]+)", text)), names)
                self.assertIn(f"/transcriber:{command.stem}`", index)

    def test_no_command_keeps_a_template_placeholder(self):
        for command in COMMANDS:
            self.assertEqual(re.findall(r"\{+[A-Za-z_]+\}+", command.read_text()), [], command.name)

    def test_every_command_has_a_playbook_scenario(self):
        tested = set()
        for skill in ("sk-cli", "sk-setup"):
            playbook = ROOT / f"{skill}--skilled-transcriber/manual-testing-playbook"
            index = (playbook / "manual-testing-playbook.md").read_text()
            for scenario in playbook.glob("*/*.md"):
                found = re.search(r"^- Prompt: `/transcriber:([a-z-]+)", scenario.read_text(), re.M)
                if found and f"{scenario.parent.name}/{scenario.name})" in index:
                    tested.add(found[1])
        self.assertEqual(tested, {command.stem for command in COMMANDS})


if __name__ == "__main__":
    unittest.main()

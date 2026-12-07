import importlib.util
import subprocess
import tempfile
import unittest
from pathlib import Path
from unittest.mock import patch


SCRIPT = Path(__file__).resolve().parent.parent / "scripts" / "update-versions.py"
spec = importlib.util.spec_from_file_location("update_versions", SCRIPT)
updater = importlib.util.module_from_spec(spec)
spec.loader.exec_module(updater)


class UpdateVersionsTest(unittest.TestCase):
    def setUp(self):
        self.temp = tempfile.TemporaryDirectory()
        self.addCleanup(self.temp.cleanup)
        self.root = Path(self.temp.name)
        self.workflow = self.root / ".github" / "workflows" / "build.yml"
        self.workflow.parent.mkdir(parents=True)
        self.dockerfile = self.root / "Dockerfile"
        self.dockerfile.write_text(
            "ARG ORCA_IDE_VERSION=1.0.0\n"
            "ARG GITHUB_CLI_VERSION=2.0.0\n"
            "ARG NVM_VERSION=0.1.0\n"
            "ARG NODE_VERSION=--lts\n"
        )
        self.workflow.write_text("steps:\n  - uses: actions/checkout@v3 # comment\n")

    @staticmethod
    def releases(command, **kwargs):
        versions = {
            "stablyai/orca": "v1.2.3",
            "cli/cli": "v2.3.4",
            "nvm-sh/nvm": "v0.41.0",
            "actions/checkout": "v7.0.1",
        }
        repo = command[2][len("repos/") : -len("/releases/latest")]
        return versions[repo] + "\n"

    @patch.object(updater.subprocess, "check_output", side_effect=releases)
    def test_updates_pins_and_preserves_floating_version(self, api):
        updater.update(self.root)
        self.assertEqual(
            self.dockerfile.read_text(),
            "ARG ORCA_IDE_VERSION=1.2.3\n"
            "ARG GITHUB_CLI_VERSION=2.3.4\n"
            "ARG NVM_VERSION=0.41.0\n"
            "ARG NODE_VERSION=--lts\n",
        )
        self.assertEqual(
            self.workflow.read_text(), "steps:\n  - uses: actions/checkout@v7 # comment\n"
        )
        updater.update(self.root)
        self.assertEqual(self.workflow.read_text(), "steps:\n  - uses: actions/checkout@v7 # comment\n")

    @patch.object(updater.subprocess, "check_output")
    def test_failure_does_not_write_partial_updates(self, api):
        before = self.dockerfile.read_text()
        api.side_effect = ["v1.2.3\n", subprocess.CalledProcessError(1, "gh")]
        with self.assertRaises(subprocess.CalledProcessError):
            updater.update(self.root)
        self.assertEqual(self.dockerfile.read_text(), before)

    @patch.object(updater.subprocess, "check_output", return_value="not-a-version\n")
    def test_rejects_unexpected_release_tags(self, api):
        with self.assertRaises(ValueError):
            updater.update(self.root)


if __name__ == "__main__":
    unittest.main()

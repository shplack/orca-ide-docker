import os
from pathlib import Path
import subprocess
import tempfile
import unittest


ENTRYPOINT = Path(__file__).resolve().parents[1] / "entrypoint.sh"


class EntrypointTests(unittest.TestCase):
    def run_entrypoint(self, daemon, docker, orca, uid="568"):
        with tempfile.TemporaryDirectory() as directory:
            path = Path(directory)
            commands = {
                "id": f"echo {uid}",
                "dockerd-rootless.sh": daemon,
                "docker": docker,
                "orca-ide": orca,
            }
            for name, body in commands.items():
                command = path / name
                command.write_text(f"#!/bin/bash\n{body}\n")
                command.chmod(0o755)
            env = os.environ.copy()
            env.update(
                PATH=f"{path}:{env['PATH']}",
                MOCK_DIR=directory,
                XDG_RUNTIME_DIR=f"{directory}/run",
                ORCA_IDE_PORT="6768",
                ORCA_IDE_PAIRING_ADDRESS="ws://localhost:6768",
            )
            result = subprocess.run(
                ["bash", str(ENTRYPOINT)],
                env=env,
                capture_output=True,
                text=True,
                timeout=10,
            )
            pid_file = path / "daemon-pid"
            if pid_file.exists():
                with self.assertRaises(ProcessLookupError):
                    os.kill(int(pid_file.read_text()), 0)
            return result

    def test_server_exit_stops_daemon(self):
        result = self.run_entrypoint(
            'echo "$$" > "$MOCK_DIR/daemon-pid"; exec sleep 30',
            "exit 0",
            "exit 7",
        )
        self.assertEqual(result.returncode, 7, result.stderr)

    def test_daemon_startup_failure_is_reported(self):
        result = self.run_entrypoint("exit 1", "exit 1", "exit 0")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Docker daemon exited during startup", result.stderr)

    def test_daemon_exit_stops_server(self):
        result = self.run_entrypoint(
            'echo "$$" > "$MOCK_DIR/daemon-pid"; sleep 1; exit 0',
            "exit 0",
            "exec sleep 30",
        )
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("Docker daemon exited unexpectedly", result.stderr)

    def test_root_is_rejected(self):
        result = self.run_entrypoint("exit 0", "exit 0", "exit 0", uid="0")
        self.assertNotEqual(result.returncode, 0)
        self.assertIn("non-root user", result.stderr)


if __name__ == "__main__":
    unittest.main()

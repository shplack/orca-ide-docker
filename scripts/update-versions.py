#!/usr/bin/env python3
"""Update pinned Dockerfile and GitHub Actions versions to their latest releases."""

import re
import subprocess
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCKER_VERSIONS = {
    "ORCA_IDE_VERSION": "stablyai/orca",
    "GITHUB_CLI_VERSION": "cli/cli",
    "NVM_VERSION": "nvm-sh/nvm",
}
ACTION_PATTERN = re.compile(
    r"(?m)^([ \t]*-?[ \t]*uses:[ \t]*)([A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+)@v(\d+)([ \t]*(?:#.*)?)$"
)


def latest_version(repo):
    tag = subprocess.check_output(
        ["gh", "api", f"repos/{repo}/releases/latest", "--jq", ".tag_name"],
        text=True,
    ).strip()
    if not re.fullmatch(r"v\d+\.\d+\.\d+", tag):
        raise ValueError(f"{repo}: unexpected latest release tag {tag!r}")
    return tag[1:]


def update(root):
    dockerfile = root / "Dockerfile"
    text = dockerfile.read_text()
    versions = {}
    for arg, repo in DOCKER_VERSIONS.items():
        versions[repo] = latest_version(repo)
        text, count = re.subn(
            rf"(?m)^(ARG {arg}=)[^\s]+$",
            lambda match: match.group(1) + versions[repo],
            text,
        )
        if count != 1:
            raise ValueError(f"Expected exactly one {arg} declaration, found {count}")

    updates = {dockerfile: text}
    workflow_dir = root / ".github" / "workflows"
    for path in sorted(workflow_dir.glob("*.y*ml")):

        def replace_action(match):
            repo = match.group(2)
            if repo not in versions:
                versions[repo] = latest_version(repo)
            major = versions[repo].split(".")[0]
            return f"{match.group(1)}{repo}@v{major}{match.group(4)}"

        updates[path] = ACTION_PATTERN.sub(replace_action, path.read_text())

    for path, content in updates.items():
        if path.read_text() != content:
            path.write_text(content)
            print(f"Updated {path.relative_to(root)}")


if __name__ == "__main__":
    update(ROOT)

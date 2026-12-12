# Orca IDE Docker image

The image includes Orca IDE, GitHub CLI, Azure CLI and Node.js (with npm and npx). Interactive Bash shells also provide nvm, which installs user-managed Node versions under `~/.nvm`; the bundled Node remains available when the home directory is mounted.

Run `./tests/smoke-test-image.sh` to build and smoke-test the image locally with Docker. Pass an image tag to test an existing image instead.

The weekly update workflow opens or updates a pull request for the latest stable Orca IDE, GitHub CLI, NVM and GitHub Actions major releases. It builds and smoke-tests the updated image before creating the pull request. The repository must allow GitHub Actions to create pull requests. Node uses the latest LTS release, while Ubuntu and Azure CLI are resolved during each build. To update the pinned versions locally, authenticate the GitHub CLI and run `python3 scripts/update-versions.py`.

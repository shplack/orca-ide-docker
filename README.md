# Orca IDE Docker image

The image includes Orca IDE, GitHub CLI, Azure CLI and Node.js (with npm and npx). Interactive Bash shells also provide nvm, which installs user-managed Node versions under `~/.nvm`; the bundled Node remains available when the home directory is mounted.

Rootless Docker-in-Docker starts automatically alongside Orca, with Docker Compose (`docker compose`) and BuildKit builds (`docker buildx`). Both run as the `orca` user (UID/GID 568 by default), not root. The outer container still requires `--privileged` for nested user namespaces and mounts; this is not a strong host isolation boundary, so use it only in a trusted environment. Do not mount the host Docker socket.

For Docker Compose on the feature branch:

```yaml
services:
  orca:
    image: ghcr.io/shplack/orca-ide:feature-docker-in-docker
    privileged: true
    ports:
      - "6768:6768"
    volumes:
      - orca-home:/orca
      - orca-docker:/var/lib/docker

volumes:
  orca-home:
  orca-docker:
```

Remove any `user: "0:0"` override. The image sets `DOCKER_HOST` to the rootless socket and stores Docker data on a volume at `/var/lib/docker` to avoid nested overlay filesystem errors. Existing bind mounts and Docker data volumes must be writable by UID/GID 568; data from the previous rootful daemon should not be reused. To use different IDs, rebuild with `--build-arg ORCA_UID=1000 --build-arg ORCA_GID=1000` (choose IDs not already used in the base image); a runtime `user:` override alone does not configure the subordinate UID/GID mappings required by rootless Docker.

Run `./tests/smoke-test-image.sh` to build and smoke-test the image locally with Docker. Pass an image tag to test an existing image instead.

The weekly update workflow opens or updates a pull request for the latest stable Orca IDE, GitHub CLI, NVM and GitHub Actions major releases. It builds and smoke-tests the updated image before creating the pull request. The repository must allow GitHub Actions to create pull requests. Node uses the latest LTS release, while Ubuntu and Azure CLI are resolved during each build. To update the pinned versions locally, authenticate the GitHub CLI and run `python3 scripts/update-versions.py`.

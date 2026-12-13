#!/usr/bin/env bash

set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then
  echo "Rootless Docker and Orca must run as the image's non-root user; remove any root user override." >&2
  exit 1
fi

mkdir -p "${XDG_RUNTIME_DIR}"
chmod 700 "${XDG_RUNTIME_DIR}"

dockerd-rootless.sh --data-root /var/lib/docker &
docker_pid=$!
orca_pid=

cleanup() {
  trap - EXIT
  if [ -n "$orca_pid" ]; then
    kill "$orca_pid" 2>/dev/null || true
  fi
  kill "$docker_pid" 2>/dev/null || true
  if [ -n "$orca_pid" ]; then
    wait "$orca_pid" 2>/dev/null || true
  fi
  wait "$docker_pid" 2>/dev/null || true
}
trap cleanup EXIT
trap 'exit 143' TERM
trap 'exit 130' INT

for ((attempt = 0; attempt < 60; attempt++)); do
  if docker info >/dev/null 2>&1; then
    break
  fi
  if ! kill -0 "$docker_pid" 2>/dev/null; then
    echo "Docker daemon exited during startup." >&2
    exit 1
  fi
  sleep 1
done

if ! docker info >/dev/null 2>&1; then
  echo "Docker daemon did not become ready within 60 seconds." >&2
  exit 1
fi

orca-ide serve --port "${ORCA_IDE_PORT}" --pairing-address "${ORCA_IDE_PAIRING_ADDRESS}" &
orca_pid=$!

status=0
wait -n "$docker_pid" "$orca_pid" || status=$?
if ! kill -0 "$docker_pid" 2>/dev/null && [ "$status" -eq 0 ]; then
  echo "Docker daemon exited unexpectedly." >&2
  status=1
fi
exit "$status"

#!/usr/bin/env bash

set -euo pipefail

image="${1:-orca-ide-smoke-test:local}"

if [ "$#" -eq 0 ]; then
  docker build --platform linux/amd64 --tag "$image" .
fi

docker run --rm --entrypoint /bin/bash "$image" -euo pipefail -c '
  node --version
  npm --version
  npx --version
  ip -Version
  lsof -v
  unzip -v
  zip -v
  output="$(npx --yes --package cowsay@1.6.0 cowsay orca-node-smoke-test)"
  [[ "$output" == *orca-node-smoke-test* ]]
'

docker run --rm --tmpfs /orca:rw,mode=1777 --user 1000:1000 \
  --entrypoint /bin/bash "$image" -ic '
  set -euo pipefail
  node --version
  npm --version
  npx --version
  nvm --version
  [[ "$NVM_DIR" == "$HOME/.nvm" ]]
'

container_id="$(docker run -d --privileged "$image")"
cleanup() {
  status=$?
  if [ "$status" -ne 0 ]; then
    docker logs "$container_id" >&2 || true
  fi
  docker rm -f "$container_id" >/dev/null || true
}
trap cleanup EXIT

for ((attempt = 0; attempt < 90; attempt++)); do
  if docker exec "$container_id" docker info >/dev/null 2>&1; then
    break
  fi
  if [ "$(docker inspect -f '{{.State.Running}}' "$container_id")" != true ]; then
    echo "Docker-in-Docker container exited during startup." >&2
    exit 1
  fi
  sleep 1
done
docker exec "$container_id" docker info >/dev/null
docker exec "$container_id" /bin/bash -euo pipefail -c '
  [[ "$(id -u)" -ne 0 ]]
  docker info --format "{{json .SecurityOptions}}" | grep -q rootless
'
docker exec "$container_id" docker run --rm hello-world
printf 'FROM scratch\nLABEL orca-buildx-smoke=true\n' \
  | docker exec -i "$container_id" docker buildx build --load -t orca-buildx-smoke -
printf 'services:\n  hello:\n    image: hello-world\n' \
  | docker exec -i "$container_id" docker compose -p orca-smoke -f - run --rm hello
docker stop -t 30 "$container_id" >/dev/null

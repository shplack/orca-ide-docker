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

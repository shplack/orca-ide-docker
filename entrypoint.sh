#!/usr/bin/env bash

set -euo pipefail

touch "${BASH_ENV}"
grep -qxF '. "${BASH_ENV}"' "${HOME}/.bashrc" 2>/dev/null \
  || echo '. "${BASH_ENV}"' >> "${HOME}/.bashrc"

if [ ! -s "${HOME}/.nvm/nvm.sh" ]; then
  curl -fsSo- "https://raw.githubusercontent.com/nvm-sh/nvm/v${NVM_VERSION}/install.sh" | PROFILE="${BASH_ENV}" bash
fi

echo node > "${HOME}/.nvmrc"
export NVM_DIR="${HOME}/.nvm"
source "${NVM_DIR}/nvm.sh"
nvm install ${NODE_VERSION}

exec orca-ide serve --port "${ORCA_IDE_PORT}" --pairing-address "${ORCA_IDE_PAIRING_ADDRESS}"

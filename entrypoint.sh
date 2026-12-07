#!/usr/bin/env bash

set -euo pipefail

exec orca-ide serve --port "${ORCA_IDE_PORT}" --pairing-address "${ORCA_IDE_PAIRING_ADDRESS}"

#!/usr/bin/env bash
# Runs ON THE SERVER after an update (see DEPLOY.md). This app gets its own Node version; the
# server's default Node, pm2 itself and the other sites on it are left alone.
set -euo pipefail
APP=azurestandard
NODE_MAJOR=26
cd "$(dirname "$0")/.."

# nvm isn't loaded in a non-interactive shell, and isn't written for `set -eu`
export NVM_DIR="${NVM_DIR:-$HOME/.nvm}"
set +eu
. "$NVM_DIR/nvm.sh"
set -eu

# In a subshell, so that `nvm install` switching versions doesn't affect pm2 below.
( set +eu; nvm install "$NODE_MAJOR" >/dev/null ) || { echo "could not install Node $NODE_MAJOR"; exit 1; }
APP_NODE="$(set +eu; nvm which "$NODE_MAJOR")"
export APP_NODE
[ -x "$APP_NODE" ] || { echo "Node $NODE_MAJOR not found"; exit 1; }

pm2 startOrReload deploy/ecosystem.config.cjs --update-env

# Prove the running process really uses it (/proc is Linux only).
sleep 2
pid="$(pm2 pid "$APP")"
if [ -d /proc ]; then
  running="$(readlink "/proc/$pid/exe")"
  [ "$running" = "$(readlink -f "$APP_NODE")" ] || { echo "$APP is running on $running, expected $APP_NODE"; exit 1; }
  echo "$APP (pid $pid) is running on $running"
fi
pm2 save

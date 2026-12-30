#!/usr/bin/env bash
# update.sh — safe box update: local backup → hermes update → agy update →
# restart gateway + dashboard → run doctor.
# Usage: ./scripts/update.sh   (or: make update)
set -euo pipefail
cd "$(dirname "$0")/.."

RK_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$RK_LIB_DIR/lib.sh"

HOST="$(rk_ssh_host || true)"
[[ -n "$HOST" ]] || { echo "No box host found (run make apply or fill hosts.yml)."; exit 2; }
INV_USER="$(rk_ssh_user)"
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10 ${INV_USER}@${HOST}"

echo "remote-agent-kit · update (${INV_USER}@${HOST})"
echo "Tip: tag a Hetzner snapshot 'before-update' in the console for instant rollback."

echo "→ running box backup first…"
$SSH 'export PATH="$HOME/.local/bin:$PATH"; if [ -x ~/.local/bin/agentbox-backup.sh ]; then ~/.local/bin/agentbox-backup.sh; else hermes backup >/dev/null 2>&1 || true; fi'

echo "→ updating Hermes…"
$SSH 'export PATH="$HOME/.local/bin:$PATH"; hermes update'

echo "→ updating agy + t3 (if installed)…"
$SSH 'export PATH="$HOME/.local/bin:$PATH"; command -v agy >/dev/null 2>&1 && agy update || true; command -v t3 >/dev/null 2>&1 && t3 update || true'

echo "→ restarting gateway + dashboard…"
$SSH 'systemctl --user restart hermes-gateway hermes-dashboard && sleep 3 && systemctl --user is-active hermes-gateway hermes-dashboard'

echo "→ running doctor…"
./scripts/doctor.sh

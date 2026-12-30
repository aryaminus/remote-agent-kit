#!/usr/bin/env bash
# ssh-config.sh — write/update a managed ~/.ssh/config block for your box:
#   Host box-x  — direct non-tmux door (used by ask.sh, scp, scripts)
#   Host agent  — interactive auto-tmux door (`ssh agent`)
# Includes ControlMaster multiplexing (faster repeated commands, fewer
# handshakes) and keepalives (clean recovery after laptop sleep/wake).
#
#   ./scripts/ssh-config.sh          # writes/updates ~/.ssh/config
#   ./scripts/ssh-config.sh --print  # preview only, do not edit ~/.ssh/config
set -euo pipefail
cd "$(dirname "$0")/.."

RK_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$RK_LIB_DIR/lib.sh"

HOST="$(rk_ssh_host || true)"
[[ -n "$HOST" ]] || { echo "No box host found (run make apply or fill ansible/inventory/hosts.yml)."; exit 2; }
USER_NAME="$(rk_ssh_user)"
KEY="$(grep -m1 'ansible_ssh_private_key_file:' ansible/inventory/hosts.yml 2>/dev/null | grep -v '^[[:space:]]*#' | awk '{print $2}' || true)"
KEY="${KEY:-~/.ssh/id_ed25519}"

BLOCK="# BEGIN remote-agent-kit (managed by scripts/ssh-config.sh)
Host box-x
    HostName ${HOST}
    User ${USER_NAME}
    IdentityFile ${KEY}
    ServerAliveInterval 30
    ServerAliveCountMax 3
    ControlMaster auto
    ControlPath ~/.ssh/cm-%r@%h:%p
    ControlPersist 10m

Host agent
    HostName ${HOST}
    User ${USER_NAME}
    IdentityFile ${KEY}
    ServerAliveInterval 30
    ServerAliveCountMax 3
    ControlMaster auto
    ControlPath ~/.ssh/cm-%r@%h:%p
    ControlPersist 10m
    RemoteCommand tmux attach-session -t main 2>/dev/null || tmux new-session -A -s main
    RequestTTY yes
# END remote-agent-kit"

if [[ "${1:-}" == "--print" ]]; then
  printf '%s\n' "$BLOCK"
  exit 0
fi

mkdir -p ~/.ssh
chmod 700 ~/.ssh
CFG="$HOME/.ssh/config"
touch "$CFG"
chmod 600 "$CFG"

python3 - "$CFG" "$BLOCK" <<'PYEOF'
import re, sys
cfg_path, block = sys.argv[1], sys.argv[2]
with open(cfg_path, encoding="utf-8") as fh:
    content = fh.read()
pat = re.compile(r"# BEGIN remote-agent-kit \(managed by scripts/ssh-config\.sh\).*?# END remote-agent-kit\n?", re.S)
if pat.search(content):
    new = pat.sub(block + "\n", content)
else:
    sep = "" if (not content or content.endswith("\n")) else "\n"
    new = content + sep + "\n" + block + "\n"
with open(cfg_path, "w", encoding="utf-8") as fh:
    fh.write(new)
PYEOF
chmod 600 "$CFG"

echo "Updated ~/.ssh/config for ${USER_NAME}@${HOST}:"
echo "  ssh agent                 # interactive tmux session (survives disconnect)"
echo "  ssh box-x <cmd>           # direct command / scp / ask.sh"
echo "  ./scripts/ask.sh \"hi\"     # one-shot question from this terminal"

#!/usr/bin/env bash
# rollback.sh — Law of Unintended Consequences, handled: every change must
# have a way back. Restores ~/.hermes on the server from a local backup
# tarball (made by scripts/backup.sh), after snapshotting current state.
# Interactive by design (Principle of Least Astonishment): restoring
# overwrites live agent memory/skills, so it always asks first.
set -euo pipefail
cd "$(dirname "$0")/.."

RK_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$RK_LIB_DIR/lib.sh"

HOST="$(rk_ssh_host || true)"
INV_USER="$(rk_ssh_user)"
[[ -n "$HOST" ]] || { echo "No box host found (run make apply or fill hosts.yml)."; exit 2; }
SSH="ssh ${INV_USER}@${HOST}"

FILE="${1:-}"
if [[ -z "$FILE" ]]; then
  echo "Local backups:"
  ls -t backups/agent-*.tar.gz* 2>/dev/null || { echo "  (none — run: make backup)"; exit 1; }
  echo
  read -r -p "Restore which file? (path) " FILE
fi
[[ -f "$FILE" ]] || { echo "Not found: $FILE"; exit 1; }

echo
echo "This will OVERWRITE ~/.hermes on ${HOST} (memory, skills, sessions)"
echo "with: ${FILE}"
echo "Current state is snapshotted first to ~/backups/pre-rollback-<date>.tar.gz"
read -r -p "Type RESTORE to continue: " confirm
[[ "$confirm" == "RESTORE" ]] || { echo "Aborted. Nothing changed."; exit 0; }

TS="$(date +%Y%m%d-%H%M%S)"
echo "→ snapshotting current state on server…"
$SSH "tar -czf ~/backups/pre-rollback-${TS}.tar.gz -C ~/.hermes . 2>/dev/null; echo snapshot-ok"

echo "→ uploading ${FILE}…"
rsync -avz --progress "$FILE" "${INV_USER}@${HOST}:~/backups/restore-incoming.tgz"

echo "→ stopping gateway, restoring, restarting…"
$SSH 'systemctl --user stop hermes-gateway hermes-dashboard 2>/dev/null;
      tar -xzf ~/backups/restore-incoming.tgz -C ~/.hermes;
      rm ~/backups/restore-incoming.tgz;
      systemctl --user start hermes-gateway hermes-dashboard;
      sleep 5; systemctl --user is-active hermes-gateway'

echo
echo "Restore done. Verify: make doctor — and message the bot."
echo "Changed your mind? The pre-rollback snapshot is ~/backups/pre-rollback-${TS}.tar.gz"

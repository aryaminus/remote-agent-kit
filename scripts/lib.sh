#!/usr/bin/env bash
# lib.sh — shared helpers for remote-agent-kit scripts. No side effects.

# rk_agent_host: box tailnet hostname. Precedence: local hosts.yml
# per-host override > group_vars default > agentbox.
rk_agent_host() {
  local h
  h="$(grep -h 'agent_hostname:' ansible/inventory/hosts.yml ansible/inventory/group_vars/all.yml 2>/dev/null | grep -v '^[[:space:]]*#' | head -1 | awk '{print $2}' || true)"
  printf '%s' "${h:-agentbox}"
}

# rk_ssh_user: box login user from hosts.yml, fallback agentbox.
rk_ssh_user() {
  local u
  u="$(grep -m1 'ansible_user:' ansible/inventory/hosts.yml 2>/dev/null | grep -v '^[[:space:]]*#' | awk '{print $2}' || true)"
  printf '%s' "${u:-agentbox}"
}

# rk_tscli: argv of a working tailscale CLI (App-bundled first on macOS — the
# store app ships no PATH binary), or empty when none is up.
rk_tscli() {
  if /Applications/Tailscale.app/Contents/MacOS/Tailscale status >/dev/null 2>&1; then
    printf '%s' "/Applications/Tailscale.app/Contents/MacOS/Tailscale"; return
  fi
  command -v tailscale >/dev/null 2>&1 && tailscale status >/dev/null 2>&1 && printf '%s' "tailscale" || true
}

# rk_tailnet_ip: box's 100.x Tailscale IP if local tailnet is up and sees it.
rk_tailnet_ip() {
  local cli host
  cli="$(rk_tscli)"
  [[ -z "$cli" ]] && return 0
  host="$(rk_agent_host)"
  "$cli" status 2>/dev/null | awk -v h="$host" '$2 == h {print $1; exit}' || true
}

# rk_ssh_host: single source of truth for reaching the box over SSH.
# Order:
#   1) Tailscale IP (if local tailnet is up — works even when SSH is tailnet-locked)
#   2) ansible_host in ansible/inventory/hosts.yml (unless it's a 100.64.0.0/10
#      tailnet IP while local Tailscale is down — works for non-Hetzner boxes too)
#   3) terraform output -raw server_ipv4 (Hetzner public IP fallback)
rk_ssh_host() {
  local tip inv tf
  tip="$(rk_tailnet_ip)"
  if [[ -n "$tip" ]]; then
    printf '%s' "$tip"; return 0
  fi
  inv="$(grep -m1 'ansible_host:' ansible/inventory/hosts.yml 2>/dev/null | grep -v '^[[:space:]]*#' | awk '{print $2}' || true)"
  if [[ -n "$inv" && "$inv" != CHANGEME* ]]; then
    if ! [[ "$inv" =~ ^100\.(6[4-9]|[7-9][0-9]|1[0-1][0-9]|12[0-7])\. ]]; then
      printf '%s' "$inv"; return 0
    fi
  fi
  tf="$(terraform -chdir=terraform output -raw server_ipv4 2>/dev/null || true)"
  if [[ -n "$tf" ]]; then
    printf '%s' "$tf"; return 0
  fi
  [[ -n "$inv" && "$inv" != CHANGEME* ]] && { printf '%s' "$inv"; return 0; }
  return 1
}

# rk_https_url: https://<host>.<tail>.ts.net or empty. Needs: tailnet up.
rk_https_url() {
  local cli host suf
  cli="$(rk_tscli)" || return 0
  [[ -z "$cli" ]] && return 0
  host="$(rk_agent_host)"
  suf="$("$cli" status --json 2>/dev/null | python3 -c 'import json,sys
try:
    print(json.load(sys.stdin).get("MagicDNSSuffix", ""))
except Exception:
    print("")' || true)"
  [[ -n "$host" && -n "$suf" ]] && printf 'https://%s.%s' "$host" "$suf"
}

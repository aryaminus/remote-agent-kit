#!/usr/bin/env bash
# login.sh — guided auth, API key, and remote-UI setup for your box.
#
#   ./scripts/login.sh           # interactive menu + live status table
#   ./scripts/login.sh status    # show what's logged in / wired on the box
#   ./scripts/login.sh keys      # add/update any API key in .env + `make models`
#   ./scripts/login.sh agy       # Google account login for Antigravity CLI
#   ./scripts/login.sh claude    # Anthropic login for Claude Code
#   ./scripts/login.sh codex     # ChatGPT device login for Codex CLI
#   ./scripts/login.sh hermes    # Nous Portal OAuth login for Hermes
#   ./scripts/login.sh gh        # GitHub device login on the box
#   ./scripts/login.sh t3        # set up T3 Code remote service (Connect or Tailscale)
set -euo pipefail
cd "$(dirname "$0")/.."

RK_LIB_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
# shellcheck disable=SC1091
. "$RK_LIB_DIR/lib.sh"

HOST="$(rk_ssh_host || true)"
[[ -n "$HOST" ]] || { echo "No box host found (run make start / make apply, or fill hosts.yml)."; exit 2; }
INV_USER="$(rk_ssh_user)"
SSH="ssh -o BatchMode=yes -o ConnectTimeout=10 ${INV_USER}@${HOST}"
SSH_TTY="ssh -t -o ConnectTimeout=10 ${INV_USER}@${HOST}"

ok()   { printf '  \033[32m✓\033[0m %s\n' "$1"; }
miss() { printf '  \033[33m-\033[0m %s\n' "$1"; }

show_status() {
  echo "remote-agent-kit · auth & harness status (${INV_USER}@${HOST})"
  echo
  $SSH 'export PATH="$HOME/.local/bin:$HOME/.opencode/bin:$PATH"
    check_env() { grep -q -E "^${1}=.+" ~/.hermes/.env 2>/dev/null; }
    printf "  %-14s %s\n" "CLI / Service" "Status"
    printf "  %-14s %s\n" "-------------" "------"
    if command -v hermes >/dev/null 2>&1; then
      hermes doctor >/dev/null 2>&1 && s="ready" || s="needs model (run: make login)"
      printf "  %-14s %s\n" "hermes" "$s"
    fi
    if command -v agy >/dev/null 2>&1; then
      if check_env GEMINI_API_KEY; then s="ready (GEMINI_API_KEY)"
      elif agy login --status >/dev/null 2>&1; then s="ready (Google account)"
      else s="not signed in (run: ./scripts/login.sh agy, or add GEMINI_API_KEY)"; fi
      printf "  %-14s %s\n" "agy" "$s"
    fi
    if command -v claude >/dev/null 2>&1; then
      if check_env ANTHROPIC_API_KEY; then s="ready (ANTHROPIC_API_KEY)"
      elif [ -f ~/.claude/.credentials.json ] || [ -f ~/.claude.json ]; then s="installed (run claude /login if prompted)"
      else s="not signed in (run: ./scripts/login.sh claude, or add ANTHROPIC_API_KEY)"; fi
      printf "  %-14s %s\n" "claude" "$s"
    fi
    if command -v codex >/dev/null 2>&1; then
      if check_env OPENAI_API_KEY; then s="ready (OPENAI_API_KEY)"
      elif [ -f ~/.codex/auth.json ]; then s="ready (ChatGPT login)"
      else s="not signed in (run: ./scripts/login.sh codex, or add OPENAI_API_KEY)"; fi
      printf "  %-14s %s\n" "codex" "$s"
    fi
    if command -v opencode >/dev/null 2>&1; then
      k=""
      check_env OPENROUTER_API_KEY && k="${k}openrouter "
      check_env ZAI_API_KEY && k="${k}zai "
      check_env OPENCODE_API_KEY && k="${k}zen "
      check_env COMMANDCODE_API_KEY && k="${k}commandcode "
      [ -n "$k" ] && s="ready (${k% })" || s="no keys yet (run: ./scripts/login.sh keys)"
      printf "  %-14s %s\n" "opencode" "$s"
    fi
    if command -v pi >/dev/null 2>&1; then
      printf "  %-14s %s\n" "pi" "installed (uses env API keys or /login)"
    fi
    if command -v cmd >/dev/null 2>&1; then
      check_env COMMANDCODE_API_KEY && s="ready (COMMANDCODE_API_KEY)" || s="no key (add COMMANDCODE_API_KEY or run: cmd login)"
      printf "  %-14s %s\n" "cmd" "$s"
    fi
    if command -v gh >/dev/null 2>&1; then
      gh auth status >/dev/null 2>&1 && s="logged in" || s="not logged in (run: make gh-login)"
      printf "  %-14s %s\n" "gh" "$s"
    fi
    if command -v t3 >/dev/null 2>&1; then
      t3 service status >/dev/null 2>&1 && s="service installed (run: t3 status / t3 pair)" || s="installed (run: ./scripts/login.sh t3)"
      printf "  %-14s %s\n" "t3" "$s"
    fi
  '
}

set_keys() {
  echo "Add or update API keys in .env (typed blind, stored mode 0600, Enter to skip)."
  echo "Existing keys are kept unless you paste a new value."
  echo
  touch .env; chmod 600 .env
  local changed=0
  local entries=(
    "OPENROUTER_API_KEY:OpenRouter (Hermes + OpenCode + Pi — openrouter.ai/keys)"
    "ANTHROPIC_API_KEY:Anthropic (Claude Code + Hermes + Pi — console.anthropic.com)"
    "OPENAI_API_KEY:OpenAI (Codex + Pi — platform.openai.com/api-keys)"
    "GEMINI_API_KEY:Gemini (Antigravity agy headless + Pi — aistudio.google.com/apikey)"
    "ZAI_API_KEY:Z.AI / GLM (OpenCode zai/* & zai-coding-plan/*)"
    "COMMANDCODE_API_KEY:CommandCode (cmd CLI + OpenCode commandcode/* catalog)"
    "OPENCODE_API_KEY:OpenCode Zen (opencode.ai/auth)"
  )
  for entry in "${entries[@]}"; do
    local k="${entry%%:*}" desc="${entry#*:}" cur val
    cur="$(grep -m1 -E "^${k}=" .env 2>/dev/null | cut -d= -f2- || true)"
    if [[ -n "$cur" ]]; then
      printf '  %s [already set — Enter to keep, or paste new]: ' "$desc"
    else
      printf '  %s [Enter to skip]: ' "$desc"
    fi
    IFS= read -rs val || val=""; echo
    val="$(printf '%s' "$val" | tr -d '[:space:]')"
    if [[ -n "$val" ]]; then
      grep -v -E "^${k}=" .env > .env.tmp || true; mv .env.tmp .env
      printf '%s=%s\n' "$k" "$val" >> .env
      chmod 600 .env
      ok "$k updated in .env"
      changed=1
    fi
  done
  if [[ "$changed" == "1" ]]; then
    echo
    echo "Syncing keys & provider catalogs to the box (make models)…"
    make models
  else
    echo "No keys changed."
  fi
}

setup_t3() {
  echo "T3 Code remote setup — choose how your laptop/phone connects:"
  echo "  1) T3 Connect (easiest: desktop/web/mobile, no VPN needed)"
  echo "  2) Tailscale Serve (private tailnet HTTPS on port 8444)"
  echo "  3) Print a pairing QR for an already-running T3 server (t3 pair)"
  printf 'Choose [1]: '; IFS= read -r c || c=""; [[ -z "$c" ]] && c=1
  case "$c" in
    2) $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; t3 up --tailscale-serve --tailscale-serve-port 8444' ;;
    3) $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; t3 pair' ;;
    *) $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; t3 up --connect' ;;
  esac
}

run_action() {
  case "$1" in
    status) show_status ;;
    keys)   set_keys ;;
    agy)    $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; agy login --no-browser' ;;
    claude) echo "Opening Claude Code on the box — accept trust prompt, then type /login:"; $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; claude' ;;
    codex)  $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; codex login --device-auth || codex login' ;;
    hermes) $SSH_TTY 'export PATH="$HOME/.local/bin:$PATH"; hermes setup --portal' ;;
    gh)     ./scripts/gh-login.sh ;;
    t3)     setup_t3 ;;
    pair)   ./scripts/pair.sh --qr ;;
    *)      echo "Usage: $0 [status|keys|agy|claude|codex|hermes|gh|t3|pair]"; exit 2 ;;
  esac
}

if [[ $# -gt 0 ]]; then
  run_action "$1"
  exit 0
fi

show_status
echo
echo "What do you want to set up?"
echo "  1) Add / update API keys in .env and sync to box (make models)"
echo "  2) Antigravity CLI (agy) — Google account login (--no-browser)"
echo "  3) Claude Code — Anthropic subscription login (/login)"
echo "  4) Codex CLI — ChatGPT device login"
echo "  5) Hermes — Nous Portal OAuth (free tier)"
echo "  6) GitHub CLI (gh) — device login for PRs & issues"
echo "  7) T3 Code (t3) — remote desktop/web/mobile UI setup"
echo "  8) Perch phone app — print pairing QR"
echo "  q) Quit"
printf 'Choose: '; IFS= read -r choice || choice="q"
case "$choice" in
  1) run_action keys ;;
  2) run_action agy ;;
  3) run_action claude ;;
  4) run_action codex ;;
  5) run_action hermes ;;
  6) run_action gh ;;
  7) run_action t3 ;;
  8) run_action pair ;;
  q|Q|"") exit 0 ;;
  *) echo "Unknown choice: $choice"; exit 2 ;;
esac

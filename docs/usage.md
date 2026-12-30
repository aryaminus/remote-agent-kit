# Daily Usage Guide

Everything runs on the VPS, so closing your laptop or putting away your phone does not interrupt running agents. Public SSH (key-only, edge-firewalled to your IP) is the laptop path; Tailscale is the phone/API path.

## 1. Laptop terminal

Run once from the repo to add a managed `~/.ssh/config` block (with `ControlMaster` multiplexing and keepalives):

```bash
make ssh-config
```

This adds two aliases: `box-x` (direct non-tmux door for scripts, `scp`, and `ask.sh`) and `agent` (auto-attaching `tmux` session). Preview without editing via `./scripts/ssh-config.sh --print`.

**SSH agent forwarding (optional):** By default, git on the box uses box-local credentials (`~/.ssh/id_ed25519` and `make gh-login`). Adding `ForwardAgent yes` under `Host agent` lends your laptop's SSH keys to the box while you are connected, including to agents running there, so leave it off unless you need it. Because tmux panes outlive the login that forwarded the agent, `make deploy` installs `~/.ssh/rc` to repoint `~/.ssh/ssh_auth_sock` on each forwarded login and configures `~/.tmux.conf` to use that stable path.

Connect anytime:

```bash
ssh agent
```

On the box:

| Command | Purpose |
|---|---|
| `hermes` | Interactive Hermes agent REPL (same brain Perch and Telegram talk to) |
| `aoe` | Multi-agent coding TUI (separate tmux + git worktree per session) |
| `t3 status` | Check T3 Code remote UI service |
| `tmux` | Detach with `Ctrl+b d`, reattach on next login |
| `journalctl --user -u hermes-gateway -f` | Follow gateway logs |

**One-shot questions without opening an SSH session:**

```bash
./scripts/ask.sh "what did you do today?"
```

`ask.sh` runs `curl` inside the box over SSH against `127.0.0.1:8642` and prints the reply, so your laptop needs no VPN.

To call the API directly from your laptop instead, connect to Tailscale and use `API_SERVER_KEY` from `.env`:

```bash
curl -H "Authorization: Bearer $API_SERVER_KEY" \
     -H 'Content-Type: application/json' \
     -d '{"message":"status report: what did you do today?"}' \
     https://<box>.<your-tailnet>.ts.net/api/sessions/<id>/chat
```

## 2. Phone and web access

**Perch native app (fastest):**

```bash
make pair-qr
```

This runs the public pairing script on the box with your HTTPS Tailscale address and prints the QR code in your terminal. Scan it in Perch (**Scan to connect**), or copy the printed URL and key into **Enter details instead**. (`make pair` prints the manual steps instead of streaming the QR.)

**Perch web on your laptop:**

```bash
PERCH_REPO=~/src/perch make perch-web
```

Serves the web export at `http://localhost:8081` (requires Tailscale on your laptop and `API_SERVER_CORS_ORIGINS=http://localhost:8081` on the box).

* **Perch native:** sessions, streaming, approvals, skills, cron. Needs Tailscale signed in on the phone.
* **Perch web PWA:** hosted from the box on `:8443` over Tailscale Serve (see [tailscale-perch.md](tailscale-perch.md)).
* **Telegram:** off unless configured; polls outbound and only answers numeric IDs in `TELEGRAM_ALLOWED_USERS`.

## 3. Coding agents (AoE and T3 Code)

In `ssh agent`, run `aoe` to manage parallel coding sessions (each gets its own `tmux` pane, git worktree, and optional Docker sandbox; `aoe serve` runs its web UI):

```bash
aoe                     # TUI dashboard
aoe add --cmd claude    # Claude Code
aoe add --cmd codex     # OpenAI Codex
aoe add --cmd opencode  # OpenCode
aoe add --cmd cmd       # CommandCode
aoe add --cmd agy       # Google Antigravity CLI
aoe add --cmd pi        # Pi coding agent
aoe agents              # list detected CLIs
```

**T3 Code (`t3`):** Installed in `~/.local/bin/t3`. If you prefer a desktop/web/mobile UI over `tmux`/`aoe`, run `./scripts/login.sh t3` from your laptop, or directly on the box:

```bash
# Option A: T3 Connect (desktop/web/mobile, no VPN needed)
t3 up --connect

# Option B: Tailscale Serve (use port 8444 so it doesn't collide with Hermes on 443 or Perch on 8443)
t3 up --tailscale-serve --tailscale-serve-port 8444

# Optional: protect T3 server from OOM when heavy agents run on Linux
t3 service protect
```

Run `t3 pair` to print a pairing QR/token for the T3 Code desktop app on your Mac. Once linked, switch environments inside T3 Code (`t3 environment`) between your laptop and the remote box.

**ControlKeel governance:** `make deploy` attaches `claude`, `codex`, and `opencode` at both project scope (`~/work`) and user scope (`~/.claude.json`, `~/.codex/`, `~/.config/opencode/`). In OpenCode, press `Tab` to select `controlkeel-operator`, or pass `--agent controlkeel-operator` headless.

## 4. Auth and model keys

Run `make login` from your laptop to see what is signed in on the box, add or update any API key in `.env` (blind prompt, mode `0600`, auto-synced via `make models`), sign in to a CLI, or configure T3 Code. Each CLI talks to its own native provider:

| CLI | Auth |
|---|---|
| `agy` (Antigravity) | **Google account** (Free, AI Pro/Ultra, or Workspace): `./scripts/login.sh agy` (`agy login --no-browser`). **Headless Gemini API key:** add `GEMINI_API_KEY` from [aistudio.google.com/apikey](https://aistudio.google.com/apikey) via `./scripts/login.sh keys` (`make models` exports the key and sets `{"modelProvider": "gemini"}` in `~/.gemini/antigravity-cli/settings.json`). Remote web/mobile UI: `agy remote-control start`, or `agy --hub` + `make tunnel PORT=4400`. |
| `claude` | Direct Anthropic: `./scripts/login.sh claude` (`/login` with your Claude subscription), or add `ANTHROPIC_API_KEY` for API billing. |
| `codex` | `./scripts/login.sh codex` (ChatGPT device login), or `OPENAI_API_KEY` for API billing. |
| `opencode` | `OPENROUTER_API_KEY`, `ZAI_API_KEY` (`zai/*` PAYG and `zai-coding-plan/*` subscription), and `OPENCODE_API_KEY` (Zen) are synced into `~/.local/share/opencode/auth.json` (`0600`) and shell env so both TUI and non-login AoE sessions see them. |
| `opencode` + CommandCode | When `COMMANDCODE_API_KEY` is set, `make models` fetches your model list from `api.commandcode.ai/provider/v1/models` and writes `commandcode/*` (OpenAI chat/completions) and `commandcode-claude/*` (Anthropic Messages) into `~/.config/opencode/opencode.json` (`0600`). |
| `pi` | Uses `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, or `OPENROUTER_API_KEY` from shell env, or `/login` inside `pi`. |
| `cmd` | Uses `COMMANDCODE_API_KEY` from shell env (or `cmd login`). |

**Per-project Claude profile (optional):** If one repo needs a separate Anthropic account or isolated MCP settings, wrap it with `CLAUDE_CONFIG_DIR`:

```bash
# ~/.local/bin/<project>-claude
export CLAUDE_CONFIG_DIR="$HOME/.claude-<project>"
unset ANTHROPIC_API_KEY
cd ~/work/<project> && exec claude "$@"
```

**OpenCode default model:** To set a default model for bare `opencode run`, add `"model"` at the top level of `~/.config/opencode/opencode.json` (Ansible merges provider keys and preserves top-level settings):

```json
{ "model": "zai-coding-plan/glm-5.3" }
```

**GitHub CLI (`gh`):** Run `make gh-login` from your laptop and approve the device code at `https://github.com/login/device`. For tagging agents directly in GitHub PRs and issues (`@claude`, `/codex`, `/oc`), see [github-agents.md](github-agents.md).

## Daily cheat sheet

```bash
make login          # guided menu: status, API keys, CLI logins, T3 Code
make ssh            # shell on the box (tailnet if up, else hosts.yml / terraform IP)
make ssh-config     # write `ssh agent` (auto-tmux) + `ssh box-x` into ~/.ssh/config
make doctor         # 7-point health check (logged to logs/doctor.log)
make logs           # follow hermes-gateway journal
make models         # fast sync of .env model keys and provider catalogs (~5s)
make update         # backup, update Hermes/agy/t3, restart, doctor
make backup         # pull newest nightly tarball off-box
make pair-qr        # print Perch pairing QR in this terminal
make tunnel PORT=4400  # forward a box localhost port (devcontainers, `agy --hub`)
make allow-ip       # home IP changed? re-pin the Hetzner edge SSH rule
```

# Using your agent — the daily driver's guide

Everything runs on the box; your Mac and phone are thin clients. Close the
lid, pocket the phone — agents keep working. Public SSH (key-only, your IP)
is the laptop's door; the tailnet is the phone's; the gateway API never
faces the public internet.

## 1. From your laptop terminal (zero apps beyond ssh)

Run once from the repo to write a managed `~/.ssh/config` block (with
`ControlMaster` multiplexing for instant repeated commands and keepalives for
clean laptop sleep/wake):

```bash
make ssh-config
```

That adds two shortcuts: `box-x` (direct non-tmux door for scripts, `scp`, and
`ask.sh`) and `agent` (auto-attaching `tmux` session). To preview without
editing `~/.ssh/config`, run `./scripts/ssh-config.sh --print`.

**SSH agent on the box.** Without it, git on the box uses what the box
itself holds (`make gh-login` credentials, any key in the box's `~/.ssh`).
Adding `ForwardAgent yes` under `Host agent` additionally lends it your
laptop's keys while you're connected — and lends them to anything running
there, agents included, so leave it off if box-local credentials are enough.
tmux panes outlive the login that forwarded the agent, so `make deploy` points
them at a stable path (`~/.ssh/ssh_auth_sock`, refreshed by `~/.ssh/rc` on each
forwarded login). Shells opened before that existed need one
`export SSH_AUTH_SOCK=~/.ssh/ssh_auth_sock`. `ssh-add -l` on the box says
"Error connecting to agent" when no forwarded login is live — expected.

Then from any terminal (Warp included — see the workflows below):

```bash
ssh agent          # you're on the box, in a session that never dies
```

On the box you have, in order of power:

| Command | What you get |
|---|---|
| `hermes` | **The agent itself**, full interactive terminal REPL — chat, tools, skills, memory. This is the same brain Perch talks to. |
| `aoe` | The coding-agent workshop (§3). |
| `tmux` | Anything long-running; detach with `Ctrl+b d`, reattach next login. |
| `journalctl --user -u hermes-gateway -f` | Watch the agent think (what Perch/Telegram rides on). |

**One-shot questions without an SSH session:**

```bash
./scripts/ask.sh "what did you do today?"
```

Runs the whole request *inside* the box over SSH and prints just the reply
— your Mac needs no VPN and never holds the API key in memory beyond the
command. Warp users: an `agent-ask` workflow ships in this section's setup —
type `agent-ask <question>` anywhere. (Suggested `~/.warp/workflows/`:
`agent` → `ssh agent`, `agent-ask`, `agent-doctor`, `agent-logs`.)

Talking to the API **directly from your Mac** needs the tailnet (Tailscale
on the laptop) — the API is deliberately unreachable otherwise. Key in
`.env` (`API_SERVER_KEY`):

```bash
curl -H "Authorization: Bearer $API_SERVER_KEY" \
     -H 'Content-Type: application/json' \
     -d '{"message":"status report: what did you do today?"}' \
     https://<box>.<your-tailnet>.ts.net/api/sessions/<id>/chat
```

## 2. From your phone — native app, web PWA, or Mac web

**Easiest — one command, QR on your screen (native app path):**

```bash
make pair-qr
```

It SSHes to the box, runs the public pairing script with the correct
HTTPS address, and streams the QR into your terminal. Point the phone
camera at your own screen. No camera / prefer typing? The same output
shows the address + API key for *Enter details instead*.

Manual path (same result): `make pair` prints the steps — SSH in, run
perch-site's `pair.sh --url <https-address>`, scan.

**Perch web on your laptop** (same screens, no phone involved):

```bash
PERCH_REPO=~/src/perch make perch-web     # or: ./scripts/perch-web.sh --repo ~/src/perch
```

Serves the web export at `http://localhost:8081` — open it, *Enter details
instead*, same address + key as above. The script verifies the tailnet
route and tells you if the box needs your localhost origin allowlisted.

- **Perch native**: sessions, streaming, approvals, skills, cron — the polished
  path. Needs the Tailscale app signed in.
- **Perch web PWA** (no store/TestFlight needed): same screens from this box
  — see "Perch web PWA" in `tailscale-perch.md`. Needs the Tailscale app only.
- **Telegram** (OFF unless configured): message the bot; allow-listed to your
  numeric id. Needs nothing but Telegram itself.

## 3. The coding-agent workshop (AoE)

`ssh` in, run `aoe`. Each session = own `tmux` + git worktree, optionally
Docker-sandboxed; survives disconnects; web dashboard via `aoe serve`.

```bash
aoe                     # TUI dashboard
aoe add --cmd claude    # a Claude Code session
aoe add --cmd codex     # OpenAI Codex
aoe add --cmd opencode  # OpenCode
aoe add --cmd cmd       # CommandCode
aoe add --cmd agy       # Google Antigravity CLI
aoe add --cmd pi        # Pi coding agent (@mariozechner/pi-coding-agent)
aoe agents              # what's detected
```

**T3 Code GUI (`t3` — use the T3 Code app on your Mac/phone against this remote box):**
Installed automatically in `~/.local/bin/t3`. Runs your box's Claude Code,
Codex, Antigravity (`agy`), and other agents behind a desktop/web/mobile UI
with synced threads, diffs, and terminals.

One-time setup on the box (`ssh agent`):

```bash
# Option A — T3 Connect (easiest: works from T3 Code desktop/web/mobile, no VPN needed)
t3 up --connect

# Option B — Tailscale Serve (private tailnet HTTPS; use port 8444 so it doesn't
# collide with Hermes API on 443 or Perch PWA on 8443)
t3 up --tailscale-serve --tailscale-serve-port 8444

# Optional: protect T3 server from OOM when heavy agents run on Linux
t3 service protect
```

Connect from the **T3 Code desktop app on your laptop** (or web/phone):
* Run `t3 pair` on the box to print a QR code / pairing token, then pair from
  T3 Code on your machine (or sign in to T3 Connect if you used Option A).
* Once linked, you can switch environments inside T3 Code on your laptop
  between your local Mac and this remote box (`t3 environment` names/links
  environments) — close your laptop lid and threads keep running on the box.
* Check status anytime with `t3 status` or repair with `t3 doctor`.

**Governed by default:** every host is attached to ControlKeel twice —
per-repo (`~/work`: hooks, skills, MCP) and per-user (`~/.claude.json`,
`~/.codex/`, `~/.config/opencode/`), so governance follows you into any
project subdir. In opencode, press **Tab** and pick `controlkeel-operator`;
headless runs take `opencode run --agent controlkeel-operator "do X"`. (`cmd`
has no CK host adapter; it runs plain, skills only.)

**Model & CLI auth — one guided command (`make login`) or fast key sync (`make models`).**
Run `make login` from your laptop to see what's signed in on the box, add any
API keys into `.env` (blind prompt, mode `0600`, auto-synced), sign in to
`agy`/`claude`/`codex`/`hermes`/`gh`, or set up T3 Code. Each CLI uses its
own native provider cleanly:

| CLI | Auth lane (verified live) |
|---|---|
| `agy` (Google Antigravity) | **Two lanes:** (1) **Google account** (Free, Google AI Pro/Ultra, or Google Workspace / Team): run `agy login --no-browser` over SSH, open the URL on your laptop, paste the code back. Check with `agy login --status`. (2) **BYO Gemini API key (headless)**: put `GEMINI_API_KEY` from [aistudio.google.com/apikey](https://aistudio.google.com/apikey) in `.env` and run `make models` — Ansible exports the key and sets `{"modelProvider": "gemini"}` in `~/.gemini/antigravity-cli/settings.json` (both are required). **Remote access:** `agy remote-control start` connects the box to Antigravity Web/Mobile (`antigravity.google.com`), or run `agy --hub` on the box + `make tunnel PORT=4400` for the local web UI. |
| `claude` | Direct Anthropic: run `claude` and `/login` with your Claude subscription, **or** set `ANTHROPIC_API_KEY` in `.env` + `make models` for pay-per-token API usage. |
| `codex` | ChatGPT device login (subscription lane) **or** `OPENAI_API_KEY` in `.env` → shells (PAYG lane; bypasses free-tier caps). |
| `opencode` | `OPENROUTER_API_KEY` in `.env` — auto-wired into `~/.local/share/opencode/auth.json` (mode `0600`) and shell env, so both interactive TUI (`/connect`) and non-login AoE processes see all models. |
| `opencode` Z.AI/GLM | Auto-wired into `auth.json` for both `zai` (PAYG wallet) and `zai-coding-plan` (GLM Coding Plan subscription) from `ZAI_API_KEY`. |
| `opencode` Zen | Auto-wired from `OPENCODE_API_KEY` into `auth.json`. *"No payment method"* = Zen workspace needs billing at opencode.ai. |
| `pi` (Pi coding agent) | Reads `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, or `OPENROUTER_API_KEY` from shell env (exported automatically by `model-keys.sh`), or run `pi` and use `/login`. |
| `cmd` (CommandCode) | `COMMANDCODE_API_KEY` in `.env` → shells; runs headless. |
| `opencode` + CommandCode goat | Deploy fetches your live model catalog from `api.commandcode.ai/provider/v1/models` and writes `commandcode/*` (OpenAI chat/completions) + `commandcode-claude/*` (Anthropic Messages) into `~/.config/opencode/opencode.json` (mode `0600`). Refresh anytime with `make models`. Transient API errors warn and keep the previous catalog. |

**Per-project Claude profile (optional):** If a client project needs a separate
Anthropic account or isolated MCP/settings from your main `~/.claude`, wrap it
with `CLAUDE_CONFIG_DIR`:

```bash
# ~/.local/bin/<project>-claude
export CLAUDE_CONFIG_DIR="$HOME/.claude-<project>"
unset ANTHROPIC_API_KEY
cd ~/work/<project> && exec claude "$@"
```

First run: accept the folder-trust prompt, then `/login` with that account.
The project's own `.claude/settings*.json` still loads; user-level MCP
registrations live per config dir.

Agent subscriptions are billed by their vendors — separate from the ~€9.99
box and the free-tier Nous model your Hermes brain uses.

**GitHub on the box (`gh`, one-time, per-user — by design):** git over SSH
works out of the box, but `gh` API actions (PR comments/reviews, releases,
issues) need a login, and GitHub's device flow can *only* be approved by
the account owner in a browser — no script can or should do that for you.
One command from your Mac runs the flow on the box and prints the code
locally:

```bash
./scripts/gh-login.sh
# 1. Open:  https://github.com/login/device
# 2. Code:  XXXX-XXXX   (printed by the script, ~15-min expiry)
```

It waits for your approval, verifies the session, and cleans up after
itself. Already logged in? It just says so and exits 0. Codes expire —
rerun the script for a fresh one. For tagging agents directly inside GitHub
issues & PRs (`@claude`, `/codex`, `/oc`), see `docs/github-agents.md`.

**OpenCode Zen + free models (verified live):** Zen's own auth accepts a
key, but its default endpoint may answer *"no payment method"* — pass an
explicit model, or set your own default. To make a working model the
default for bare `opencode run` (box-local, survives redeploys — Ansible
doesn't manage this file):

```bash
# ~/.config/opencode/opencode.json — add the top-level key:
{ "model": "zai-coding-plan/glm-5.3", … }
```

## How it all fits together

```
     public internet  (only SSH:22, key-only, edge-firewalled to your IP)
                              │
 ┌────────────────────────────┴─────────────────────────────┐
 │ <box> · Ubuntu 24.04 · UFW deny-by-default               │
 │                                                          │
 │  sshd (public, your IP) ───── you ↔ box, thin clients    │
 │  Tailscale ── WireGuard mesh ──────────────────────────┐ │
 │   └── serve 443 → gateway API     valid TLS, tailnet   │ │
 │   └── serve 8443 → phone web app  valid TLS, tailnet   │ │
 │                                                          │ │
 │  hermes-gateway (systemd) ◄── the brain: Nous model,    │ │
 │   ├── API :8642  ← Perch / curl / Telegram polling      │ │
 │   └── dashboard :9119 (basic-auth)                      │ │
 │                                                          │ │
 │  AoE + Docker ── claude/codex/opencode/cmd sandboxes    │ │
 │  backups cron + Hetzner snapshots ── the undo buttons   │ │
 └──────────────────────────────────────────────────────────┘
        your Mac (SSH) / phone (tailnet) ── same live system
```

- **The brain** (Hermes + Nous model) is your always-on assistant — phone,
  terminal, API. Free tier today; swap models with `hermes model`.
- **The hands** (coding agents under AoE) are separate tools with their own
  auth and billing — you drive them deliberately, sandboxed.
- **The rules**: secrets live in `.env` files at 0600, never in git; the
  pairing QR *is* the API key; `make doctor` is the heartbeat;
  `make rollback` + snapshots are the undo.

## Daily cheat sheet

```bash
make ssh        # straight onto the box (tailnet if up, else hosts.yml / terraform IP)
make ssh-config # write 'ssh agent' (auto-tmux) + 'ssh box-x' into ~/.ssh/config
make doctor     # 7-point health, logged
make logs       # follow the gateway journal
make models     # fast sync of .env model keys + provider catalogs (~5s)
make update     # backup → hermes update → agy update → restart → doctor
make backup     # pull the newest tarball off-box
make pair-qr    # print phone pairing QR right in this terminal
make tunnel PORT=4400   # reach a devcontainer app or `agy --hub` on localhost
make allow-ip   # home IP changed (ssh times out, ping answers)? re-pin the edge rule
```

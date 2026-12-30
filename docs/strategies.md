# Setup & Usage Strategies

This kit installs the full stack so you can pick the billing model, CLI, and
access style that fits how you actually work — and change later in seconds
with `make login` or `make models`.

---

## 1. Pick Your Model & Cost Strategy

| Strategy | Monthly cost (beyond ~€9.99 box) | How to wire it |
|---|---|---|
| **$0 / Free-tier starter** | **$0** | `./scripts/login.sh hermes` (Nous Portal free tier) + `./scripts/login.sh agy` (Google Free tier) + OpenRouter `:free` models (`OPENROUTER_API_KEY`). |
| **Subscription-first (no per-token bills)** | Your existing plans | Run `make login` and sign in per tool: `claude` (Claude Pro/Max), `codex` (ChatGPT Plus/Pro), `agy` (Google AI Pro/Ultra/Workspace), plus `ZAI_API_KEY` (GLM Coding Plan → `opencode` `zai-coding-plan/*`) and `COMMANDCODE_API_KEY` (`cmd` + `opencode` `commandcode/*`). |
| **Pay-as-you-go / Headless API keys** | Usage-based | Run `./scripts/login.sh keys` (or edit `.env` directly) and add any of `OPENROUTER_API_KEY`, `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `ZAI_API_KEY`, `COMMANDCODE_API_KEY`, `OPENCODE_API_KEY`. `make models` syncs them to the box in ~5 seconds. |
| **Cost-routed hybrid (recommended)** | ~$5–20/mo | Use fast/free models for background tasks (`hermes`, `ask.sh`, quick checks) and your strongest subscription/frontier model (`claude`, `agy`, `codex`, `opencode`) for heavy coding sessions. |

**Rule of thumb:** Every CLI uses its own native provider — no hidden proxies
or cross-routing. Add or rotate keys anytime with `./scripts/login.sh keys`
(never needs a full 10-minute `make deploy`).

---

## 2. Pick How You Connect (Local Laptop + Phone → Remote Box)

| Style | Best for | One-time setup | Daily command |
|---|---|---|---|
| **Terminal + tmux / AoE** | Speed, zero extra apps, multi-agent git worktrees | `make ssh-config` | `ssh agent` → `aoe` |
| **T3 Code desktop/web/mobile** | Rich GUI (threads, diffs, terminals) on your Mac/phone driving remote agents | `./scripts/login.sh t3` (`t3 up --connect` or `--tailscale-serve-port 8444`) | Open T3 Code on your Mac and switch to the remote environment |
| **Antigravity Remote Control / Hub** | Driving `agy` from web/mobile without Tailscale | On box: `agy remote-control start` (or `agy --hub` + `make tunnel PORT=4400`) | Open `antigravity.google.com` or `http://localhost:4400` |
| **Perch phone app / PWA** | Always-on assistant chat, approvals, cron, skills | `make pair-qr` (Tailscale on phone) | Open Perch on phone |
| **One-shot terminal ask** | Quick status checks without opening SSH | `make ssh-config` | `./scripts/ask.sh "what ran overnight?"` |
| **VS Code / Cursor IDE** | Full editor over remote checkouts + devcontainers | `make ssh-config` | Remote-SSH → `box-x` |
| **GitHub PR / Issue mentions** | Triggering fixes/reviews straight from GitHub (`@claude`, `/codex`, `/oc`) | Add guarded workflow ([github-agents.md](github-agents.md)) | Comment `@claude` / `/codex` / `/oc` on a PR |

---

## 3. Keeping Everything Fast, Safe & Under Control

* **Worktrees + draft PRs:** Run parallel agents inside `aoe` (separate git
  worktrees) and have them open draft PRs (`gh pr create --draft`). Never let
  unattended agents push directly to `main`.
* **Client isolation:** Put confidential client repos in `~/clients/<name>`,
  never `~/work` ([private-workspaces.md](private-workspaces.md)). Keep client
  API keys in that project's own `0600` env file, never in this kit's `.env`.
* **Routine hygiene:** `make doctor` (health), `make update` (backup + update
  Hermes/agy/t3 + restart), `make backup` (pull slim tarball off-box),
  `make allow-ip` (if your home IP changes).

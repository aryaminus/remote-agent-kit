# Setup & Usage Strategies

Every coding CLI on the box uses its own native provider. You can change keys or sign-ins anytime with `make login` or `make models` without re-running a full deploy.

## Model & cost options

| Approach | Extra cost (beyond ~€9.99 VPS) | Setup |
|---|---|---|
| Free tier | $0 | `./scripts/login.sh hermes` (Nous Portal free tier), `./scripts/login.sh agy` (Google Free tier), and OpenRouter `:free` models (`OPENROUTER_API_KEY`). |
| Existing subscriptions | Your current plans | Run `make login` and sign in per CLI: `claude` (Claude Pro/Max), `codex` (ChatGPT Plus/Pro), `agy` (Google AI Pro/Ultra/Workspace), plus `ZAI_API_KEY` (GLM Coding Plan in `opencode`) and `COMMANDCODE_API_KEY`. |
| API keys (headless) | Pay-as-you-go | Run `./scripts/login.sh keys` to store any of `OPENROUTER_API_KEY`, `ANTHROPIC_API_KEY`, `OPENAI_API_KEY`, `GEMINI_API_KEY`, `ZAI_API_KEY`, `COMMANDCODE_API_KEY`, or `OPENCODE_API_KEY` in `.env` and sync via `make models`. |
| Hybrid | ~$5–20/mo | Use fast/free models for background tasks (`hermes`, `ask.sh`) and frontier models (`claude`, `agy`, `codex`, `opencode`) for active coding. |

## Ways to connect

| Method | Good for | One-time setup | Daily use |
|---|---|---|---|
| SSH + tmux / AoE | Fast terminal access, multi-agent git worktrees | `make ssh-config` | `ssh agent` → `aoe` |
| T3 Code app | Desktop/web/mobile GUI driving remote agents | `./scripts/login.sh t3` (`t3 up --connect` or `--tailscale-serve-port 8444`) | Switch to the remote environment in T3 Code |
| Antigravity Remote Control / Hub | Driving `agy` from web/mobile without Tailscale | On box: `agy remote-control start` (or `agy --hub` + `make tunnel PORT=4400`) | Open `antigravity.google.com` or `http://localhost:4400` |
| Perch phone app / PWA | Always-on assistant chat, approvals, cron | `make pair-qr` (Tailscale on phone) | Open Perch |
| One-shot CLI | Quick status questions without opening SSH | `make ssh-config` | `./scripts/ask.sh "what ran overnight?"` |
| VS Code / Cursor | Full IDE over remote checkouts and devcontainers | `make ssh-config` | Remote-SSH → `box-x` |
| GitHub mentions | Triggering fixes/reviews from a PR (`@claude`, `/codex`, `/oc`) | Add guarded workflow ([github-agents.md](github-agents.md)) | Comment `@claude`, `/codex`, or `/oc` |

## Operational habits

* Run parallel coding agents in `aoe` (separate git worktrees) and have them open draft PRs (`gh pr create --draft`) instead of pushing to `main`.
* Keep confidential client repos in `~/clients/<name>`, outside `~/work` ([private-workspaces.md](private-workspaces.md)). Keep client API keys in project-local `0600` files, never in this repo's `.env`.
* Routine commands: `make doctor` (health), `make update` (backup + update Hermes/agy/t3 + restart), `make backup` (pull slim tarball), `make allow-ip` (if your home IP changes).

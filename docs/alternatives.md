# Alternatives

Terraform in this repo targets Hetzner, but the Ansible playbook works on any Ubuntu 24.04 x86_64 host with SSH and sudo. Skip `make apply`, point `ansible/inventory/hosts.yml` at your server, and run `make deploy`.

## Hosting alternatives

| Goal | Option | Repo change |
|---|---|---|
| Lowest predictable always-on cost, full root | Hetzner `cx33` (default, ~€9.99/mo) | None |
| Managed private HTTPS URLs, no TLS/VPN setup | [exe.dev](https://exe.dev/vps) Personal ($20/mo pool: 50 VMs, 100 GB) | Skip Terraform; set `ansible_host` in `hosts.yml` |
| Per-second billing, VM-per-agent, disk `fork` | [boat](https://boat.dev) ($20/mo min, ~555h of 4c/8GB) | Skip Terraform; deploy onto a vessel |
| Framework for building a custom agent | [Vercel Eve](https://vercel.com/eve) | Different layer (framework, not hosting) |

### exe.dev

KVM Linux VMs with automatic edge TLS (`mybox.exe.xyz`) and account-based private sharing (`share add user@...`). Tailscale becomes optional because the exe.dev proxy handles private HTTPS, and Perch can pair via `bash pair.sh --url https://agentbox.<you>.exe.xyz:8642`.

### boat (formerly box)

Persistent Ubuntu VMs with Docker inside, per-second billing, disk-level `boat fork`, and free snapshots while stopped. Resuming a stopped vessel does not restore in-memory processes, so running services under `systemd` (as this kit does) is required. Note: renamed from `box` to `boat` in September 2026; older commit messages still say `box`.

## Multi-agent layer: AoE vs Herdr

| | Agent of Empires (default) | [Herdr](https://herdr.dev) |
|---|---|---|
| Persistence | Standard `tmux` sessions | Own multiplexer; restores layouts across reboots |
| Isolation | Docker/Podman sandboxes + git worktrees | Panes and multi-machine SSH (`herdr machine add`) |
| Web / mobile UI | Web dashboard (`aoe serve`) | Terminal-only |

AoE stays default for container sandboxing and git worktrees. For terminal-first multi-machine setups, set `enable_herdr: true` in `hosts.yml` and run `make deploy`. Both can be installed side by side, but do not run the same checkout under both at once.

## Agent runtime: Hermes vs alternatives

Hermes is the default always-on brain because it bundles an HTTP API (`:8642`), Perch mobile support, chat gateways (Telegram, Discord, WhatsApp, Signal), memory, cron, and command approvals in one user systemd service, with a free Nous Portal tier.

To skip Hermes and use this kit purely as a hardened coding-agent box, set `enable_hermes: false`, `enable_perch_api: false`, and `enable_telegram: false` in `hosts.yml`.

| Runtime | Strength | Trade-off vs Hermes |
|---|---|---|
| **Hermes Agent** (default) | Always-on assistant, Perch phone app, Telegram/chat gateways, approvals, free Nous tier | ~6.6 GB install, x86-only under systemd |
| **Antigravity CLI (`agy`)** | Installed by default; `agy remote-control start` gives web/mobile control at `antigravity.google.com` with no Tailscale, plus `agy --hub` local Web UI | Coding-first workspace agent rather than a multi-channel chat bot |
| **T3 Code (`t3`)** | Installed by default; desktop/web/mobile UI (`t3 up --connect` or `--tailscale-serve-port 8444`) driving Claude Code, Codex, and `agy` | Orchestration UI over coding CLIs rather than a standalone chat gateway |
| **Pi (`pi`)** | Installed by default; minimal TypeScript coding agent with multi-provider env and `/login` | Coding CLI; pairs with `aoe` or `tmux` |
| **OpenCode** | Provider-agnostic coding CLI (OpenRouter, Z.AI, Zen, CommandCode, custom OpenAI-compatible) | Coding-focused; no built-in Telegram or push-approval gateway |
| **Hex CLI (`hex-cli`)** | Data/BI notebook workflows via CLI and agent skills (`hex project/cell/run`) | Specific to Hex workspaces; install on demand |
| **OpenClaw** | Chat-first personal assistant plugin ecosystem | Different API contract; Perch targets Hermes's API |

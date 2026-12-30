# remote-agent-kit

Terraform + Ansible kit for running an always-on AI agent VPS on [Hetzner Cloud](https://www.hetzner.com/cloud) (Ubuntu 24.04, x86 `cx33`), with private [Tailscale](https://tailscale.com) access, [Hermes Agent](https://github.com/NousResearch/hermes-agent), [Perch](https://aryaminus.github.io/perch-site/) mobile access, [T3 Code](https://github.com/pingdotgg/t3code), and [Agent of Empires](https://github.com/agent-of-empires/agent-of-empires) (`claude`, `codex`, `opencode`, `agy`, `pi`, `cmd`).

Terraform provisions the server and edge firewall. Ansible configures the OS and services idempotently. `make` is the daily entrypoint, and `scripts/` holds small helpers.

## Architecture

```
Terraform (terraform/)          Ansible (ansible/)                Clients
┌──────────────────┐            ┌────────────────────────┐        ┌──────────────────┐
│ hcloud_firewall  │   ssh      │ common: user, UFW,     │ tailnet│ Perch app / PWA  │
│ hcloud_server    ├───────────►│ fail2ban, swap, logs   │◄──────►│ T3 Code / Web UI │
│ hcloud_ssh_key   │            │ tailscale: up (+serve) │ public │ SSH / IDE / AoE  │
└──────────────────┘            │ hermes: gateway + dash │  22    │ Telegram (opt)   │
                                │ telegram: bot (opt-in) │        └──────────────────┘
                                │ perch: api 8642 + dash │
                                │ aoe: claude/codex/agy/ │
                                │  opencode/pi/cmd + t3  │
                                │ backups: slim nightly  │
                                └────────────────────────┘
```

* SSH is key-only and edge-firewalled to your IP (`lock_ssh_to_tailnet: false` by default, so your laptop does not need a VPN client). Set `lock_ssh_to_tailnet: true` in `hosts.yml` for tailnet-only SSH.
* The API (`8642`), dashboard (`9119`), Tailscale Serve (`443`), and web PWA (`8443`) answer on the tailnet only.
* Telegram is off unless configured and uses outbound polling (no inbound ports).
* Coding agents run in isolated `tmux` sessions and optional Docker sandboxes via AoE.

## Quickstart

[![Deploy to Hetzner Cloud](https://img.shields.io/badge/Deploy_to-Hetzner_Cloud-d50c2d)](https://console.hetzner.cloud)

### Option A: Interactive wizard (recommended)

```bash
git clone https://github.com/aryaminus/remote-agent-kit.git
cd remote-agent-kit
./scripts/start.sh     # or: make start
```

`start.sh` checks local tools (and offers to install them via Homebrew on macOS), prompts for your Hetzner and Tailscale keys with blind input, writes `.env`, `terraform.tfvars`, and `hosts.yml`, shows the Terraform plan for confirmation, provisions the VPS, runs Ansible, and verifies the box with `make doctor`. Re-running resumes where you left off. Pass `--reset` to start over or `--yes` to skip confirmations.

Manual equivalent: `make init`, `make preflight`, `make plan`, `make apply`, `make deploy`, `make ssh-config`, `make doctor`.

### Option B: Hetzner Console cloud-init (no local tools)

1. Open [console.hetzner.cloud](https://console.hetzner.cloud) and create a server: Ubuntu 24.04, `cx33` (x86), your region, and your SSH public key.
2. Expand **Cloud config** at the bottom and paste:
   ```yaml
   #include
   https://raw.githubusercontent.com/aryaminus/remote-agent-kit/main/deploy/hetzner-cloud-init.yaml
   ```
3. Create the server and wait for CPU to settle in Graphs (~10 min).
4. SSH in as `agentbox@<ip>` and run `bash ~/finish.sh` to join Tailscale, pick a model, and start the services. (Secrets are prompted on the box rather than placed in cloud-init because cloud-init user-data stays readable from the metadata service.)

## Next steps

* Accounts needed first (5 min): [docs/prereqs.md](docs/prereqs.md)
* Model & connection playbooks: [docs/strategies.md](docs/strategies.md)
* Daily commands (`make login`, `make ssh`, `make models`, `make update`, `make pair-qr`): [docs/usage.md](docs/usage.md)
* GitHub PR/issue agent workflows: [docs/github-agents.md](docs/github-agents.md)
* Private repos and client workspaces: [docs/private-workspaces.md](docs/private-workspaces.md)
* Maintenance, resizing, and LUKS disk encryption: [docs/ops-runbook.md](docs/ops-runbook.md)
* Costs (~€9.99/mo VPS + model usage): [docs/costs.md](docs/costs.md)
* Alternatives (exe.dev, boat, Eve, Herdr): [docs/alternatives.md](docs/alternatives.md)
* Machine-readable index: [docs/llms.txt](docs/llms.txt)

## Layout

```
Makefile                    operator entrypoint (`make help`)
.env.example                secret keys template (placeholders only)
terraform/                  Hetzner VPS, firewall, and SSH key
ansible/                    9 idempotent configuration roles
scripts/                    setup, auth, health, backup, and check helpers
docs/                       guides, runbooks, and ADRs
.github/workflows/          CI: terraform validate, ansible syntax, shellcheck, secret scan
```

## Out of scope

* Multi-region, HA, or autoscaling. This is a single-box setup backed by snapshots and tarballs.
* Public HTTP/HTTPS reverse proxies or open 80/443 firewall rules.
* ARM (`cax*`) servers. The Hermes gateway crash-loops on aarch64 under systemd.
* External secrets managers. Local `.env` at mode `0600` + `.gitignore` + CI secret scanning is the whole model.

## Safety & Credits

* Run `make check` (`scripts/repo_check.sh`) before pushing. It blocks real-looking secrets, privileged container flags, and syntax errors.
* `.gitignore` excludes `.env`, `*.tfvars`, `*.tfstate*`, `hosts.yml`, `logs/`, and `backups/`.
* The Perch pairing QR encodes `API_SERVER_KEY`, which grants shell execution as the agent user. Treat it like a password.
* Security policy and audit commands: [SECURITY.md](SECURITY.md).

Inspired by `dbrennand/hermes-on-hetzner`, `scicco/hermzner`, `paras200/hermes-anywhere`, `benpetty/hermes-infra`, and `hermes-recipes/cheap-vps`.

License: [MIT](LICENSE).

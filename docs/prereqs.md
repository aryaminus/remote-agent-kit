# Prerequisites (5 minutes before `./scripts/start.sh`)

You only need **2 free accounts** to start (Hetzner + Tailscale). Telegram is
optional. The wizard (`./scripts/start.sh` or `make start`) asks for each value
interactively, validates it, and writes your local config files at mode `0600`.

Nothing here costs money except the Hetzner VPS itself, billed hourly
(~€0.01/hr to try; `make teardown` destroys it cleanly).

| # | What | Exact click path | Goes into |
|---|---|---|---|
| 1 | **Hetzner Cloud API token** | [console.hetzner.cloud](https://console.hetzner.cloud) → pick/create a Project → **Security** → **API Tokens** → **Generate API Token** (**Read & Write**) | `HCLOUD_TOKEN` in `.env` |
| 2 | **Tailscale auth key** | [login.tailscale.com/admin/authkeys](https://login.tailscale.com/admin/authkeys) → **Generate auth key** (**Reusable**, 90-day expiry). Also install Tailscale on your phone. | `TAILSCALE_AUTHKEY` in `.env` |
| 3 | **SSH key** (auto-created if missing) | `start.sh` offers to run `ssh-keygen -t ed25519` for you | `ssh_public_key` in `terraform.tfvars` |
| 4 | **Model access** (pick any) | Nous Portal (free OAuth, no key needed) · OpenRouter (`sk-or-v1-...`) · Anthropic (`sk-ant-...`) · Gemini (`AIza...` for `agy`) · OpenAI (`codex`) · Z.AI · CommandCode | `.env` (add/update anytime via `make models`) |
| 5 | **Telegram bot** *(optional)* | `@BotFather` → `/newbot`, and `@userinfobot` for your numeric ID (`telegram-setup.md`) | `TELEGRAM_BOT_TOKEN` + `TELEGRAM_ALLOWED_USERS` |
| 6 | **Local tools** | `terraform >= 1.5`, `ansible >= 2.15`, `ssh`, `curl` (`brew install terraform ansible` on macOS — `start.sh` offers to install them) | Your laptop |

## Easiest path (recommended)

```bash
git clone https://github.com/aryaminus/remote-agent-kit.git
cd remote-agent-kit
./scripts/start.sh
```

No laptop tools at all? Use the **One-Click Hetzner Console** path in `README.md`
(paste the 2-line `#include` cloud-init, then run `bash ~/finish.sh` on the box).

## Manual path (same steps `start.sh` automates)

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars && chmod 600 terraform/terraform.tfvars
cp ansible/inventory/hosts.yml.example ansible/inventory/hosts.yml
cp .env.example .env && chmod 600 .env
# fill the three files, then:
make init && make preflight && make plan && make apply && make deploy
make ssh-config && make doctor && make pair-qr
```

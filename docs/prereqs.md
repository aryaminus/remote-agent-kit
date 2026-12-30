# Prerequisites

You need two free accounts before running `./scripts/start.sh`: Hetzner and Tailscale. Telegram is optional. The wizard validates each input and writes local config files at mode `0600`.

The only required cost is the Hetzner VPS, billed hourly (~€0.01/hr to test; `make teardown` destroys it).

| # | Item | Where to get it | Stored as |
|---|---|---|---|
| 1 | Hetzner Cloud API token | [console.hetzner.cloud](https://console.hetzner.cloud) → Project → Security → API Tokens → Generate (Read & Write) | `HCLOUD_TOKEN` in `.env` |
| 2 | Tailscale auth key | [login.tailscale.com/admin/authkeys](https://login.tailscale.com/admin/authkeys) → Generate (Reusable, 90d). Install Tailscale on your phone too. | `TAILSCALE_AUTHKEY` in `.env` |
| 3 | SSH key | `start.sh` offers to run `ssh-keygen -t ed25519` if missing | `ssh_public_key` in `terraform.tfvars` |
| 4 | Model access | Nous Portal (free OAuth), OpenRouter, Anthropic, Gemini (`agy`), OpenAI, Z.AI, or CommandCode | `.env` (update anytime with `make login`) |
| 5 | Telegram bot (optional) | `@BotFather` (`/newbot`) and `@userinfobot` (numeric ID). See [telegram-setup.md](telegram-setup.md). | `TELEGRAM_BOT_TOKEN`, `TELEGRAM_ALLOWED_USERS` |
| 6 | Local tools | `terraform >= 1.5`, `ansible >= 2.15`, `ssh`, `curl` (`brew install terraform ansible` on macOS) | Your laptop |

## Wizard setup

```bash
git clone https://github.com/aryaminus/remote-agent-kit.git
cd remote-agent-kit
./scripts/start.sh
```

If you don't want to install Terraform or Ansible locally, use Option B (Hetzner Console cloud-init) in [README.md](../README.md).

## Manual setup

```bash
cp terraform/terraform.tfvars.example terraform/terraform.tfvars && chmod 600 terraform/terraform.tfvars
cp ansible/inventory/hosts.yml.example ansible/inventory/hosts.yml
cp .env.example .env && chmod 600 .env
# fill in the three files, then:
make init && make preflight && make plan && make apply && make deploy
make ssh-config && make doctor && make pair-qr
```

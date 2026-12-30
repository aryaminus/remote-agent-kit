# Ops Runbook

## Daily commands

| Command | Action |
|---|---|
| `make login` | Check auth status, add API keys, sign in to CLIs, or set up T3 Code |
| `make ssh` | Open a shell on the box (tailnet IP if up, else `hosts.yml` / Terraform IP) |
| `make ssh-config` | Write `ssh agent` (auto-tmux) and `ssh box-x` into `~/.ssh/config` |
| `make doctor` | Run 7 health checks (SSH, Tailscale, `/health`, both services, UFW, disk) |
| `make logs` | Follow `hermes-gateway` journal |
| `make models` | Fast sync of `.env` model keys and provider catalogs (~5s) |
| `make update` | Backup, update Hermes + `agy` + `t3`, restart services, run `doctor` |
| `make allow-ip` | Re-pin the Hetzner edge SSH rule to your current public IPv4 |
| `aoe` (on box) | Multi-agent TUI (`aoe add --cmd claude`, `agy`, `opencode`, `codex`, `pi`, `cmd`) |
| `aoe serve` (on box) | AoE web UI (reach via `make tunnel` or `tailscale serve`) |

## Weekly and monthly maintenance

* **Off-box backup:** `make backup` pulls the newest `~/backups/agent-*.tar.gz` (nightly cron writes slim, WAL-safe archives excluding reinstallable browser/node/venv caches and skips if free disk < 2 GB).
* **Restore:** `make rollback FILE=backups/agent-<date>.tar.gz` snapshots current state first, asks for `RESTORE` confirmation, and restores `~/.hermes`.
* **Updates:** tag a Hetzner snapshot `before-update` in the console, then run `make update`.
* **Resize (e.g. `cx33` → `cx43` for 16 GB devcontainers):** tag a snapshot, change `server_type` in `terraform/terraform.tfvars`, verify `make plan` shows 1 to change and 0 to destroy, then run `make apply`. The server powers off briefly (tmux/containers drop) and boots with the new size. With `keep_disk = false` (default), the disk grows and cannot be shrunk later.
* **Key rotation:** rotate `TAILSCALE_AUTHKEY` every 90 days; revoke leaked Telegram tokens via `@BotFather` (`/revoke`) and re-run `--tags telegram`; rotate `API_SERVER_KEY` yearly (blank it, regenerate, re-deploy, re-pair phones).

## Troubleshooting

| Symptom | Check |
|---|---|
| Telegram bot silent | `systemctl --user status hermes-gateway`; verify `TELEGRAM_ALLOWED_USERS` is numeric and only one poller is running |
| `gateway install` did nothing | Upstream prompt issue; re-run `--tags telegram` (already pipes `printf 'n\nY\n'`) |
| Services die on reboot | `loginctl show-user <user> -p Linger` must be `yes` |
| SSH times out after reboot, gateway still up | `ssh.socket` was disabled without enabling `ssh.service`. Recover via Perch/Telegram (`sudo systemctl enable --now ssh`) or Hetzner rescue (`mount /dev/sda1 /mnt && chroot /mnt systemctl enable ssh.service`) |
| Phone cannot reach API | Confirm `API_SERVER_HOST=0.0.0.0`, UFW tailnet rule on 8642/443, and Tailscale active on both ends |
| Perch 401 after restart | Session token wasn't pinned; re-run `--tags perch` and re-pair |
| Approval never arrives | Default `smart` mode may auto-handle it; pending approvals time out closed (300s). Enable `perch-approvals` (`NTFY_TOPIC` in `.env`) for push alerts |
| Disk full | Check `df -h`; Docker logs are capped (`10m × 3`), journald is capped (`300M`), and `docker system prune` reclaims old images |

## Teardown

`make teardown` destroys the VPS and firewall (asks first). Hetzner snapshots and local `./backups/` remain. Remove the machine from your Tailscale admin console afterwards.

## Optional LUKS2 root-disk encryption

A box migrated with [scripts/encrypt-root.sh](../scripts/encrypt-root.sh) puts `/` on LUKS2 (`sda2` → `cryptroot`) with a 1 GiB unencrypted `/boot` (`sda1`). Hetzner Cloud has no vTPM, so every reboot waits for the passphrase before Tailscale or any agent starts.

* **Unlock:** `make unlock` (early-boot dropbear SSH on public IP port 22, your key only; run `make allow-ip` first if your IP changed). Enter the passphrase and the box finishes booting in ~1 minute.
* **Console fallback:** Hetzner Console → `>_`. The `Please unlock disk cryptroot:` prompt may scroll above boot logs, but it is still listening — type the passphrase (US keyboard layout) and press Enter.
* **Recovery:** if you lose the passphrase, the disk is unrecoverable; rebuild from an off-box backup. Containers and tmux sessions do not auto-resume after unlock.
* **Verify:** `lsblk -o NAME,FSTYPE,MOUNTPOINTS /dev/sda && sudo cryptsetup status cryptroot`.

# Private Network & Phone Access (Tailscale, Perch, Telegram)

Everything runs on the box, so both your laptop and phone connect to the same live services.

| Method | What you get | Client requirements | Cost |
|---|---|---|---|
| Laptop SSH (`make ssh` / `ssh agent`) | Full shell, `aoe`, `tmux`, `herdr` | `ssh` only (unless `lock_ssh_to_tailnet: true`, which requires Tailscale) | $0 |
| T3 Code app | Desktop/web/mobile GUI over remote coding agents | T3 Code app (`t3 up --connect` needs no VPN; `--tailscale-serve-port 8444` uses Tailscale) | $0 |
| Perch native app | Sessions, streaming, approvals, skills, cron | Perch + Tailscale app on phone | $0 |
| Perch web PWA | Same Perch UI in mobile Safari (Add to Home Screen) | Tailscale app on phone | $0 |
| Telegram bot (off by default) | Chat from any device | Telegram only (bot polls outbound) | $0 |

## Tailscale Personal is free

Tailscale's Personal plan is $0 for up to 6 users and unlimited devices, including MagicDNS, ACLs, Tailscale SSH, and Tailscale Serve. Paid tiers ($8/user/mo) only apply past 6 users or for business features (SCIM/MDM).

## Alternatives to Tailscale

The Ansible roles only require SSH access, so you can disable `enable_tailscale` in `hosts.yml` and swap the network layer:

* **Headscale:** self-hosted open-source Tailscale control server (same WireGuard mesh, no Tailscale account, more maintenance).
* **ZeroTier:** free up to 25 nodes, fewer features than Tailscale.
* **Plain WireGuard:** zero third parties, manual key/peer management per device.
* **Cloudflare Tunnel:** no open ports and public HTTPS URLs, at the cost of routing traffic through Cloudflare's edge.

## Pairing Perch (iPhone vs Android)

iOS App Transport Security blocks cleartext HTTP to `100.x` CGNAT addresses, so iPhones must connect over HTTPS using the MagicDNS name (`https://<hostname>.<tailnet>.ts.net`). The `tailscale` role configures `tailscale serve --bg --https=443 http://127.0.0.1:8642` for this.

Enabling Tailscale Serve requires a one-time toggle in the Tailscale admin console (**DNS → HTTPS certificates**). If it is not enabled yet, `make deploy` prints the approval URL; enable it and re-run.

1. Install Tailscale on your phone (and on macOS, use the App Store app rather than Homebrew userspace mode so browsers and SSH route over the tunnel).
2. Run `make pair-qr` from your laptop to stream the pairing QR directly into your terminal, or run `make pair` for manual instructions.
3. In Perch, choose **Scan to connect** (or **Enter details instead** with the printed HTTPS URL and API key).

## Optional Perch hardening scripts

On the box, you can download and run the public scripts from `perch-site` (`curl -fsSL https://aryaminus.github.io/perch-site/<name> -o <name> && bash <name>`):

1. `enable-approvals.sh`: sets `approvals.mode: manual` and memory write approval so the agent asks before dangerous commands instead of relying on `smart` mode.
2. `ntfy-setup.sh`: creates an ntfy topic for push approval alerts while Perch is closed. (If `NTFY_TOPIC` is set in `.env`, `make deploy` installs and enables the `perch-approvals` hook plugin automatically.)

## Perch web PWA (no TestFlight or store build)

If you build a Perch web export (`pnpm export:web` tarball) and set `perch_web_tarball` in `hosts.yml`, the `perch` role serves it from a non-root `python3 -m http.server` unit (`www-data`) behind `tailscale serve` on port `8443`. On iOS: sign in to Tailscale, open `https://<box>.<tailnet>.ts.net:8443/` in Safari, tap **Share → Add to Home Screen**, and enter the HTTPS address and API key. (PWA credentials stay in tab memory rather than the keychain, and notifications only fire while open.)

`PERCH_WEB_ORIGIN` in `.env` is only needed when hosting the web build on a different origin (such as `make perch-web` on `http://localhost:8081`).

## Editor & mobile SSH clients

* **Phone/tablet SSH:** Termius or Blink Shell pointed at the tailnet IP or MagicDNS name.
* **VS Code / Cursor:** Remote-SSH to `box-x` (from `make ssh-config`) or the tailnet IP.

## Security & lockout recovery

* The pairing QR encodes `API_SERVER_KEY`, which grants shell execution as the agent user. Never screenshot it into chat.
* `HERMES_DASHBOARD_SESSION_TOKEN` is pinned in `.env` so dashboard restarts do not unpair phones.
* **Home IP changed (SSH times out, ping still answers):** run `make allow-ip` to update the Hetzner firewall rule, or SSH over the tailnet (`ssh agentbox@<100.x>`).
* **Locked out completely:** open Hetzner Console → web console (`>_`), check `tailscale status`, revert `ListenAddress` in `/etc/ssh/sshd_config`, and run `systemctl restart ssh`.

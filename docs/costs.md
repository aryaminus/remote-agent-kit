# Costs

Hetzner EU pricing (mid-2026; US regions are slightly higher). The VPS is the only mandatory spend; everything else in the stack is free or billed directly by whichever model provider you choose.

## Monthly breakdown

| Item | Cost | Notes |
|---|---|---|
| Hetzner VPS (`cx33` default) | ~€9.99/mo | 4 vCPU, 8 GB RAM, 80 GB disk (x86). Billed hourly; `make teardown` stops billing. |
| Hetzner VPS (`cx23` fallback) | ~€6.49/mo | 2 vCPU, 4 GB RAM, 40 GB disk (x86). Tight once Playwright/browser tasks run. |
| Hetzner VPS (`cx43` upgrade) | Check console | 8 vCPU, 16 GB RAM, 160 GB disk (x86). Good for heavy devcontainer toolkits. |
| Hetzner daily snapshot | ~€0.50/mo (40 GB) | Optional (~€0.012/GB/mo), recommended before updates. |
| Egress | €0 (20 TB/mo included) | Effectively unlimited for agent traffic. |
| Tailscale (Personal) | $0 | Up to 6 users, unlimited devices, MagicDNS, ACLs, Serve. |
| Telegram, Perch, AoE, T3 Code, Herdr | $0 | Free / open-source tools talking directly to your box. |
| Model usage | $0–20/mo typical | Nous Portal and Google `agy` have free tiers; OpenRouter `:free` models work ($10 top-up raises limits from 50 to 1,000 req/day). Paid subscriptions or API keys are billed by each vendor. |

## Alternatives at a glance

| Host | Pricing | Best fit |
|---|---|---|
| Hetzner `cx33` (default) | ~€9.99/mo fixed | Predictable always-on box, full root control |
| [exe.dev](https://exe.dev/vps) Personal | $20/mo pool (50 VMs, 100 GB) | Managed private HTTPS links with zero TLS setup |
| [boat](https://boat.dev) | $20/mo min (~555h of 4c/8GB, per-second) | Bursty workloads, VM-per-agent, disk-level `fork` |

Details in [alternatives.md](alternatives.md).

## Why x86 and 40+ GB disk

* **x86 only (never ARM `cax*`):** The Hermes gateway crash-loops on aarch64 under systemd.
* **Disk matters more than RAM:** The gateway idles around 280 MB RAM, but the full Hermes toolchain (Chromium, Node, Python) takes ~6.6 GB on disk, plus Docker images and backups. Keep at least 40 GB.

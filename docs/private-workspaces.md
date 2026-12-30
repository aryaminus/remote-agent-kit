# Private Repos & Client Workspaces

How to keep personal private repos and confidential client devcontainers on the same box without mixing credentials or context.

## 1. Private repositories

* **Auth:** the `aoe` role generates `~/.ssh/id_ed25519` on the box. Add the public key at **github.com → Settings → SSH keys** (or as a single-repo deploy key), and run `make gh-login` for `gh` API access.
* **Location:** clone personal repos into `~/work/<repo>` so AoE and ControlKeel project hooks find them.
* **After a force-push / history rewrite:** `git pull` will not fast-forward and the old checkout still holds scrubbed objects. Move the old directory out of `~/work`, clone fresh, verify nothing local was unique (`git log --branches --not --remotes`, `git status --ignored`), and delete the old copy.
* **Auto-pull read-mostly repos:** list repo names in `auto_pull_repos: [myrepo]` in `hosts.yml` and `make deploy` installs a 30-minute `git pull --ff-only` cron (never merges or rewrites local edits).
* **Repo vs machine config:** tracked files (`.claude/settings.json`, `AGENTS.md`, skills) travel with the clone; local files (`.claude/settings.local.json`, `claude mcp add`) must be recreated on the box.

## 2. Confidential client material

Every coding agent sends the files it reads to its model provider (Hermes to Nous/OpenRouter, Claude Code to Anthropic, `agy` to Google/Gemini, OpenCode to its configured providers). Check each client's terms before putting their code on the box.

* **Keep client code outside `~/work`** (for example `~/clients/<name>`) so `~/work` hooks, AoE defaults, and general prompts do not wander into it.
* **Unix users are not a security boundary here.** The admin user is in the `docker` group (root-equivalent), so a separate OS user cannot block container bind-mounts. If a client's terms forbid the providers on this box, use a separate VPS.
* **Keep client credentials project-local.** Store client keys at mode `0600` inside that project, never in git and never in this kit's `.env` (which deploys to `~/.hermes/.env` and is inherited by every agent). Before running `devcontainer up`, check `.devcontainer/devcontainer.json` for bind mounts of `~/.claude`, `~/.codex`, or `~/.config/opencode`, and confirm inside the container (`env | grep -i base_url`) that it uses the client's endpoint.

## 3. Devcontainer toolkits

The `toolchain` role installs Docker `buildx` (BuildKit, required for heredoc Dockerfiles), `@devcontainers/cli`, and `unzip` (preserves symlinks):

```bash
scp toolkit.zip box-x:~/clients/<name>/
ssh agent
cd ~/clients/<name> && unzip toolkit.zip
cd <toolkit>/<devcontainer-folder>
devcontainer up --workspace-folder .
devcontainer exec --workspace-folder . bash
```

* Run long builds inside `tmux` so SSH disconnects do not kill them.
* Forward published container ports over SSH (`make tunnel PORT=3000`) and open `http://localhost:3000` locally.
* **Published Docker ports bypass UFW.** Docker writes its own iptables rules, so a container port bound to `0.0.0.0` is not blocked by UFW. The Hetzner edge firewall (SSH from `my_ip` only) is what keeps those ports off the internet. Never open inbound firewall rules for devcontainer ports; tunnel instead.
* VS Code Remote-SSH (`box-x`) + **Dev Containers: Reopen in Container** works directly against the box's Docker daemon.

## 4. Sizing

The default `cx33` (4 vCPU / 8 GB / 80 GB) fits the gateway and several coding agents. Heavy devcontainer toolkits often need 16 GB RAM and more disk: set `server_type = "cx43"` (8 vCPU / 16 GB / 160 GB) in `terraform/terraform.tfvars`, run `make plan` (verify 0 to destroy), and `make apply`. Run `docker system prune` between projects to reclaim image space.

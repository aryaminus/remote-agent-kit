# remote-agent-kit — operator entrypoint. Run `make help`.
SHELL := /bin/bash
-include .env
export

TF := terraform -chdir=terraform
ANS := ansible-playbook -i ansible/inventory/hosts.yml ansible/playbook.yml
SSH_USER = $$(. ./scripts/lib.sh && rk_ssh_user)
SSH_HOST = $$(. ./scripts/lib.sh && rk_ssh_host || echo '<server-ip — see hosts.yml or terraform output>')

.PHONY: help start init preflight plan apply deploy models login update pair pair-qr perch-web ssh ssh-config unlock allow-ip tunnel doctor backup ck-replica rollback logs teardown check verify gh-login

help: ## show every command
	@grep -E '^[a-z-]+:.*?## ' Makefile | sort | awk 'BEGIN {FS = ":.*?## "}; {printf "  \033[36m%-12s\033[0m %s\n", $$1, $$2}'

start: ## interactive zero-to-agent-box wizard
	./scripts/start.sh

init: ## one-time: terraform init + ansible collections
	$(TF) init
	ansible-galaxy collection install -r ansible/collections/requirements.yml -p ./ansible/collections
	@echo "Next: fill terraform/terraform.tfvars + ansible/inventory/hosts.yml + .env, then: make preflight"

preflight: ## local safety gate: verify tools, secrets, keys, and syntax before spending
	./scripts/preflight.sh

plan: ## review what Terraform will create (no changes)
	$(TF) plan

apply: ## provision the VPS + firewall (~60s)
	$(TF) apply
	@echo "VPS up. Copy the server IPv4 into ansible/inventory/hosts.yml, then: make deploy"

deploy: ## configure everything via Ansible (~10 min). Needs TAILSCALE_AUTHKEY.
	@test -n "$(TAILSCALE_AUTHKEY)" || (echo "TAILSCALE_AUTHKEY is empty — set it in .env"; exit 1)
	@HOST="$$(. ./scripts/lib.sh && rk_ssh_host || true)"; \
	  EXTRA=""; [ -n "$$HOST" ] && EXTRA="-e ansible_host=$$HOST"; \
	  $(ANS) $$EXTRA --extra-vars "@.env.json" 2>/dev/null || $(ANS) $$EXTRA
	@echo "Done. Then: make ssh-config && make pair-qr"

models: ## fast sync of model API keys + provider catalogs (opencode/claude/agy/codex/cmd)
	@HOST="$$(. ./scripts/lib.sh && rk_ssh_host || true)"; \
	  EXTRA=""; [ -n "$$HOST" ] && EXTRA="-e ansible_host=$$HOST"; \
	  $(ANS) $$EXTRA --tags models

login: ## guided menu: add API keys, sign in to agy/claude/codex/hermes/gh, or set up T3 Code
	./scripts/login.sh

update: ## backup, update Hermes + agy, restart services, run doctor
	./scripts/update.sh

pair: ## print pairing info (Perch QR via server script + Telegram test)
	./scripts/pair.sh

gh-login: ## GitHub device login ON the box (one-time, prints code here)
	./scripts/gh-login.sh

pair-qr: ## fetch the pairing QR from the box and print it HERE — point phone at this screen
	./scripts/pair.sh --qr

perch-web: ## run the Perch web app on THIS Mac against your cloud box
	./scripts/perch-web.sh

ssh: ## ssh to the box (tailnet IP if up, else hosts.yml / terraform IP)
	ssh $(SSH_USER)@$(SSH_HOST)

ssh-config: ## write/update managed 'agent' + 'box-x' shortcuts in ~/.ssh/config
	./scripts/ssh-config.sh

unlock: ## after a reboot: type the disk passphrase into the box's early-boot SSH (LUKS root)
	ssh -o UserKnownHostsFile=~/.ssh/known_hosts.unlock -o StrictHostKeyChecking=accept-new \
	  root@$$(terraform -chdir=terraform output -raw server_ipv4)

allow-ip: ## home IP changed? re-pin the edge SSH rule to this machine's IP
	./scripts/allow-ip.sh

tunnel: ## forward a box port here (PORT=4300) — devcontainers or `agy --hub` (4400)
	@test -n "$(PORT)" || (echo "usage: make tunnel PORT=<port>"; exit 1)
	@echo "http://localhost:$(PORT) → box 127.0.0.1:$(PORT) (Ctrl-C to close)"
	ssh -N -L $(PORT):127.0.0.1:$(PORT) $(SSH_USER)@$(SSH_HOST)

doctor: ## 7-point health check against the live box
	./scripts/doctor.sh

backup: ## snapshot reminder + pull an agent-data tarball
	./scripts/backup.sh

ck-replica: ## exact replica of local ControlKeel state onto the box (WAL-safe)
	./scripts/ck-replica.sh

rollback: ## restore ~/.hermes on the server from a local backup (asks first)
	./scripts/rollback.sh $(FILE)

logs: ## follow the gateway journal on the server
	ssh $(SSH_USER)@$(SSH_HOST) 'journalctl --user -u hermes-gateway -f'

teardown: ## DESTROYS the VPS (asks first). Snapshots survive if kept.
	$(TF) destroy

check: ## secret scan + syntax checks (also runs in CI)
	./scripts/repo_check.sh

verify: ## every local gate: repo_check + terraform validate + ansible syntax + shellcheck
	./scripts/repo_check.sh
	terraform -chdir=terraform init -backend=false
	terraform -chdir=terraform validate
	@if command -v ansible-playbook >/dev/null 2>&1; then \
	  ansible-playbook -i ansible/inventory/hosts.yml.example --syntax-check ansible/playbook.yml; \
	else echo "(ansible not installed — CI covers syntax check)"; fi
	@if command -v shellcheck >/dev/null 2>&1; then \
	  shellcheck -S warning scripts/*.sh; \
	else echo "(shellcheck not installed — CI covers it)"; fi

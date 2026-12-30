# GitHub & Coding-Agent Workflows

Two ways to connect your box and coding agents to GitHub:
1. **Box → GitHub (push, branches, PRs)** — agents work on your box in isolated worktrees and open draft PRs for you to review.
2. **GitHub → Agent (`@claude`, `/codex`, `/oc`)** — tag an agent directly inside an Issue or PR comment so GitHub Actions runs it and opens a PR.

---

## 1. Box → GitHub (zero friction, human-in-the-loop)

`make deploy` generates an ed25519 key on the box and pins GitHub's host key. Complete two one-time steps:

1. **Git over SSH:** add the public key printed by `make deploy` (or `ssh box-x 'cat ~/.ssh/id_ed25519.pub'`) at **github.com → Settings → SSH keys** (or as a repo deploy key for least privilege).
2. **GitHub CLI (`gh`) API access:** run from your laptop:
   ```bash
   make gh-login
   ```
   Approve the one-time device code at `https://github.com/login/device`. Now `gh pr create`, `gh issue list`, and `gh pr review` work from the box.

**Recommended Git workflow for agents:**
* **One worktree per agent:** `aoe` automatically gives each session its own git worktree so parallel agents never clobber each other's working tree.
* **Branch + draft PR, never push to `main`:** instruct agents to commit to a feature branch and open a draft PR (`gh pr create --draft --fill`). You review the diff on GitHub (desktop or mobile) and merge.
* **Commit identity:** set `GIT_AUTHOR_EMAIL` in `.env` to your GitHub noreply address (`<id>+<user>@users.noreply.github.com`) so personal emails don't leak into public commits.

---

## 2. Tagging Agents Directly in GitHub Issues & PRs

Add a workflow file in **your target repo's** `.github/workflows/` to trigger an agent from any PR or issue comment.

> **Security rule (non-negotiable on public repos):** ALWAYS restrict triggers with `github.event.comment.author_association` (`OWNER`, `MEMBER`, or `COLLABORATOR`). Without that check, any stranger on the internet can comment `@claude` on your repo, burn your API key, and execute code in CI.

### `@claude` — Claude Code Action (`anthropics/claude-code-action`)

Fastest setup: run `/install-github-app` inside `claude`, or add `.github/workflows/claude.yml`:

```yaml
name: Claude Code
on:
  issue_comment:
    types: [created]
  pull_request_review_comment:
    types: [created]

jobs:
  claude:
    if: |
      contains(github.event.comment.body, '@claude') &&
      contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.comment.author_association)
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
      issues: write
    steps:
      - uses: actions/checkout@v4
      - uses: anthropics/claude-code-action@v1
        with:
          anthropic_api_key: ${{ secrets.ANTHROPIC_API_KEY }}
```

### `/codex` — OpenAI Codex Action (`openai/codex-action`)

```yaml
name: Codex
on:
  issue_comment:
    types: [created]

jobs:
  codex:
    if: |
      contains(github.event.comment.body, '/codex') &&
      contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.comment.author_association)
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
    steps:
      - uses: actions/checkout@v4
      - uses: openai/codex-action@v1
        with:
          openai_api_key: ${{ secrets.OPENAI_API_KEY }}
```

### `/oc` — OpenCode Action (`anomalyco/opencode-action`)

Works with OpenRouter, Z.AI, Zen, or any supported provider key in repo secrets:

```yaml
name: OpenCode
on:
  issue_comment:
    types: [created]

jobs:
  opencode:
    if: |
      contains(github.event.comment.body, '/oc') &&
      contains(fromJSON('["OWNER","MEMBER","COLLABORATOR"]'), github.event.comment.author_association)
    runs-on: ubuntu-latest
    permissions:
      contents: write
      pull-requests: write
    steps:
      - uses: actions/checkout@v4
      - uses: anomalyco/opencode-action@v1
        with:
          api_key: ${{ secrets.OPENCODE_API_KEY }}
```

---

## 3. Box vs GitHub Actions — When to Use Which

| Need | Best tool |
|---|---|
| Long-running refactors, multi-agent worktrees, interactive steering, mobile/desktop GUI | **Your box** (`aoe`, `t3 serve`, `agy`, `pi`, `claude`, `opencode`, `codex`) |
| Quick PR review, small issue fix from your phone while away from SSH | **GitHub Actions mention** (`@claude` / `/codex` / `/oc`) |
| Private client repos with strict provider rules | **Your box** in `~/clients/<name>` ([private-workspaces.md](private-workspaces.md)) — never send client code to untrusted runners |

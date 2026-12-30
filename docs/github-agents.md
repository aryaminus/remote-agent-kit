# GitHub & Coding-Agent Workflows

There are two ways to connect coding agents to GitHub:
1. **Box → GitHub**: agents work on your box in git worktrees and open draft PRs for review.
2. **GitHub → Agent**: mention `@claude`, `/codex`, or `/oc` in an issue or PR comment so GitHub Actions runs the agent.

## 1. Box → GitHub

`make deploy` creates an ed25519 SSH key on the box and pins GitHub's host key. Two one-time steps finish the setup:

1. **Git SSH:** copy the public key (`ssh box-x 'cat ~/.ssh/id_ed25519.pub'`) into **github.com → Settings → SSH keys** (or a single-repo deploy key).
2. **GitHub CLI (`gh`):** run `make gh-login` from your laptop and approve the device code at `https://github.com/login/device`.

Good defaults for agent-driven repos:
* Use `aoe` so each agent session gets its own git worktree.
* Have agents commit to a feature branch and open a draft PR (`gh pr create --draft --fill`) rather than pushing to `main`.
* Set `GIT_AUTHOR_EMAIL` in `.env` to your GitHub noreply address (`<id>+<user>@users.noreply.github.com`) so your personal email stays out of public commits.

## 2. Tagging agents in GitHub issues and PRs

Add a workflow file in your target repo's `.github/workflows/`.

> **Important for public repos:** Always gate triggers on `github.event.comment.author_association` (`OWNER`, `MEMBER`, or `COLLABORATOR`). Without that check, anyone on GitHub can trigger your workflow, spend your API credits, and run code in CI.

### `@claude` (`anthropics/claude-code-action`)

Run `/install-github-app` inside `claude`, or add `.github/workflows/claude.yml`:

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

### `/codex` (`openai/codex-action`)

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

### `/oc` (`anomalyco/opencode-action`)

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

## 3. Box vs GitHub Actions

| Task | Where to run it |
|---|---|
| Long refactors, parallel worktrees, interactive steering | Your box (`aoe`, `t3`, `agy`, `claude`, `opencode`, `codex`, `pi`) |
| Quick PR review or small issue fix from your phone | GitHub Actions (`@claude`, `/codex`, `/oc`) |
| Private client code with strict provider rules | Your box in `~/clients/<name>` ([private-workspaces.md](private-workspaces.md)) |

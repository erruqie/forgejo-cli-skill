<div align="center">

# 🦊 forgejo-cli-skill

**An [Agent Skill](https://agentskills.io) that teaches AI coding agents to drive Forgejo with the `fj` CLI — correctly, safely, without guessing syntax.**

[![Validate](https://github.com/erruqie/forgejo-cli-skill/actions/workflows/validate.yml/badge.svg)](https://github.com/erruqie/forgejo-cli-skill/actions/workflows/validate.yml)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)
[![Agent Skills](https://img.shields.io/badge/Agent%20Skills-compatible-8A2BE2)](https://agentskills.io/specification)
[![fj](https://img.shields.io/badge/forgejo--cli-v0.7.0-orange)](https://codeberg.org/forgejo-contrib/forgejo-cli)

English · [Русский](README.ru.md)

</div>

---

## Install

```bash
npx skills add erruqie/forgejo-cli-skill
```

That's it. The [`skills`](https://www.npmjs.com/package/skills) CLI finds `skills/forgejo-cli` in this repo and links it into the agents it detects (Claude Code, Codex, OpenCode and other Agent Skills clients). Run `npx skills add --help` for the agent/scope flags of your version, and `npx skills update` to pull newer versions.

<details>
<summary>Manual install</summary>

Copy (or symlink) the folder `skills/forgejo-cli` — keep the name — into the skills directory of your agent:

| Agent | User-wide | Project |
|---|---|---|
| Claude Code | `~/.claude/skills/forgejo-cli/` | `.claude/skills/forgejo-cli/` |
| Codex | `~/.agents/skills/forgejo-cli/` | `.agents/skills/forgejo-cli/` |
| OpenCode | `~/.config/opencode/skills/forgejo-cli/` | `.opencode/skills/forgejo-cli/` (also reads `.claude/` and `.agents/`) |

```bash
git clone https://github.com/erruqie/forgejo-cli-skill && cd forgejo-cli-skill
mkdir -p ~/.agents/skills && cp -R skills/forgejo-cli ~/.agents/skills/
chmod +x ~/.agents/skills/forgejo-cli/scripts/*.sh
```
More notes: [docs/INSTALL.md](docs/INSTALL.md).
</details>

**Prerequisites:** the [`fj`](https://codeberg.org/forgejo-contrib/forgejo-cli) binary on `PATH` (documentation verified against **v0.7.0**; see the [upstream install page](https://codeberg.org/forgejo-contrib/forgejo-cli/wiki/Installation)), `git`, and a login you create yourself: `fj -H your.forgejo.host auth login`.

## Why

`fj` has ~200 commands, no JSON output, and several traps: `-R` means *git remote name* (not repo) and must sit **before** the subcommand for `pr`/`user`/`org`; a GitHub remote silently becomes a bogus Forgejo call (`410 Gone`); PR ids are *guessed from your branch* when omitted; `pr merge` asks nothing and checks nothing; milestone names match by substring; exit code `0` often means nothing. Agents that guess get these wrong.

This skill gives them verified syntax, a target-resolution algorithm, and safety rules — built from the installed binary, its `--help`, the v0.7.0 source and read-only runs against real servers.

## What agents can do with it

| Area | Covered |
|---|---|
| Repos | view, create, fork, migrate, edit, labels, units (feature toggles), clone, stars/watch, guarded delete |
| Issues | search, view, create (templates), edit, comment, assign, close, dependencies/blockers, milestones |
| Pull requests | search, view (files/diff/commits), CI + mergeability, create (incl. fork → upstream, AGit), checkout, review requests, guarded merge |
| Releases & tags | create/edit/delete, assets, server-side tags |
| Actions | runs, dispatch, variables, secrets (with secret-handling rules) |
| Wiki · Users · Orgs | read/clone wiki, profile, SSH/GPG keys, orgs, teams, org labels |
| Meta | auth & multi-instance, git ↔ fj division of labour, output parsing, troubleshooting |

Try prompts such as *"find open issues about timeouts in acme/widgets on git.example.com"*, *"open a PR from my branch and wait for CI"*, *"cut release v2.0.0 with this tarball"*.

## Design

- **Explicit targets.** Every write uses `fj -H HOST … OWNER/REPO#N`; auto-detection is documented (with the real truth table from the source) but never trusted for writes.
- **Non-interactive.** Never opens `$EDITOR` or answers prompts on its own; bodies come from `--body`/`--body-file`.
- **Risk tiers R0–R3** with exact-object confirmation for destructive actions; no secrets in argv, logs or chat; `keys.json` is never read.
- **Honest limits.** Lists what `fj` can't do (formal PR review, Actions logs, JSON…) and documents v0.7.0 bugs found in the source.
- **Progressive disclosure.** `SKILL.md` is ~120 lines; 14 reference files are loaded on demand.

```
skills/forgejo-cli/
├── SKILL.md                      # entrypoint: rules, targeting algorithm, task router
├── references/
│   ├── command-reference.md      # all 203 commands, syntax + verification status
│   ├── repo-targeting.md         # host / repo / remote resolution
│   ├── authentication.md   safety.md   troubleshooting.md   output-and-automation.md
│   ├── repository-management.md  issues.md   pull-requests.md   releases-and-tags.md
│   └── actions.md   wiki.md   users-and-organizations.md   git-integration.md
└── scripts/
    ├── fj-preflight.sh           # read-only: version, logins, remotes, whoami
    └── fj-command-tree.sh        # detect drift between installed fj and the reference
```

## Verification

Every command is tagged **VERIFIED** (run, read-only), **SOURCE-VERIFIED**, **HELP-VERIFIED** or **UNVERIFIED** in the command reference. Coverage check: `skills/forgejo-cli/scripts/fj-command-tree.sh --check skills/forgejo-cli/references/command-reference.md` (203/203 paths). Independent fresh-context agents answered 19 tasks from the skill alone. Full results and disclosure: [docs/AUDIT.md](docs/AUDIT.md).

## Contributing

PRs welcome — especially verification of `UNVERIFIED` items and updates for newer `fj` releases (unreleased `pr wip`/`pr unwip`, `release create --body-file` are noted as absent from v0.7.0). Run `python3 tools/validate.py` before submitting.

## License

[MIT](LICENSE). Not affiliated with Forgejo or the forgejo-cli authors.

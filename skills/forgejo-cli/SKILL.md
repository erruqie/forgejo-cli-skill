---
name: forgejo-cli
description: Operate Forgejo (and Codeberg/Gitea-compatible) instances from the command line with the `fj` CLI (forgejo-cli v0.7.x). Use when the user wants to view, create or change Forgejo repositories, issues, pull requests, milestones, releases, tags, Actions runs/variables/secrets, wikis, organizations, teams or user keys, or when a git remote points to a Forgejo/Codeberg host and the task involves issues, PRs, CI status or releases. Covers safe repo/host targeting, authentication, non-interactive usage, and what `fj` cannot do.
compatibility: Requires the `fj` binary (tested with v0.7.0) and git on PATH, plus network access to a Forgejo instance where the user is logged in (`fj auth list`).
metadata:
  fj-version-verified: "0.7.0"
  source: https://codeberg.org/forgejo-contrib/forgejo-cli
---

# forgejo-cli (`fj`)

`fj` talks to the Forgejo HTTP API. It does **not** replace `git`. It has no JSON output; output is human text. Many commands open `$EDITOR` or prompt on stdin when an argument is omitted, so agents must always pass every value explicitly.

## 0. Hard rules

1. **`git` for code, `fj` for Forgejo objects.** Branches, commits, diff, push, pull, local tags, merge conflicts -> `git`. Issues, PRs, labels, milestones, releases, Actions, org/team, user settings -> `fj`. Never invent an `fj` command for a git operation. See [git-integration](references/git-integration.md).
2. **Resolve and state the target before any write** (section 2). Never rely on auto-detection for a mutating command; pass host and repo explicitly.
3. **Never run interactive forms.** Always give body/title/message inline (`--body`, `--body-file`, positional text). A missing value opens `$EDITOR`, which in agent shells may be a no-op (`EDITOR=true`) and silently submit empty content. Run commands that may prompt with `< /dev/null`.
4. **No secrets in argv, logs, or chat.** Do not read `keys.json`. Do not ask the user to paste tokens. See [authentication](references/authentication.md) and [safety](references/safety.md).
5. **Writes need user intent; destructive writes need explicit confirmation naming the exact target** (`host/owner/repo`, number, name). Tiers and the list of commands with no confirmation prompt are in [safety](references/safety.md). Never pipe `y`/`yes` into a prompt on your own.
6. **Exit code 0 does not mean success.** Several failures and cancellations exit 0 (unknown label, cancelled delete prompt, failing CI in `pr status`). Always verify the result with a read command (section 5).
7. **Check the installed syntax if unsure:** `fj <group> <sub> --help`. If `fj version` is not `v0.7.x`, run `scripts/fj-command-tree.sh` and compare with [command-reference](references/command-reference.md). Unreleased (main branch) features such as `pr wip`/`pr unwip` and `release create --body-file` do not exist in v0.7.0.

## 1. Preflight (once per task)

```bash
scripts/fj-preflight.sh            # version, logged-in hosts, git remotes, whoami (read-only)
scripts/fj-preflight.sh -H git.example.com   # same, forcing the host
```
Equivalent by hand: `fj version`, `fj auth list` (hostnames only), `git remote -v`, `fj -H HOST whoami`.
If the host is not in `fj auth list`, requests are anonymous: public reads work, writes fail with `unauthorized`. Ask the user to run `fj -H HOST auth login` (browser) or `auth add-token` themselves.

## 2. Target resolution (host + repo + remote)

Flags are not interchangeable:

| Flag | Meaning | Format |
|---|---|---|
| `-H, --host` | Forgejo instance (global, any position) | `git.example.com` or `https://git.example.com`; use `http://host:port` for plain-HTTP instances |
| `-r, --repo` | Repo to operate on (only where listed) | `owner/name`, `host/owner/name`, `https://host/owner/name` |
| `-R, --remote` | **Name of a local git remote** (not a repo, not a URL) | e.g. `origin`, `upstream` |
| `-C, --cwd` | `chdir` before running; affects git-remote detection | path |
| issue/PR id | `N`, `owner/repo#N`, `host/owner/repo#N` | the id itself can carry the repo |

**Placement traps (verified):** `-R` is accepted anywhere for `issue`, `milestone`, `wiki`, `actions`, `tag`, `release`, but for `pr`, `user`, `org` it must come **before the subcommand** (`fj pr -R origin view 3`; `fj pr view -R origin 3` is a usage error, exit 2). `fj whoami` uses lowercase `-r/--remote`. `fj repo create -r` means "name of the new remote". `repo view/readme/star/watch/browse/fork` take `-R`; `repo clone/delete/edit/labels/units/migrate/create` do not. `pr assign/unassign/depend/block` take the PR via `-p/--pr`, not positionally.

**Auto-detection order** (only when `--repo` / id carries no repo): `-R name` -> the only remote -> upstream remote of the current branch (ignored if `-H` given and hosts differ) -> a remote whose host equals `-H`. Not in a git repo, or several remotes with no upstream and no `-H`: error `no repo info specified`. `fj` never checks that a remote is a Forgejo server: a GitHub remote gives `unexpected status code 410 Gone`. Full table: [repo-targeting](references/repo-targeting.md).

**Algorithm before every task:**
1. Ask/derive: which instance and which `owner/repo`? If the user gave a URL, parse it (`https://HOST/OWNER/REPO/issues/12` -> host, repo, #12).
2. If inside a clone: `git remote -v` and `git rev-parse --abbrev-ref @{u}`. If the remote host is not Forgejo or there are several remotes, do not auto-detect.
3. **Default to the explicit form**: `fj -H HOST <group> <sub> ... OWNER/REPO#N` for issue/PR commands, `fj -H HOST <group> -r OWNER/REPO <sub>` for repo-scoped groups, `fj -H HOST repo view OWNER/REPO` for `repo` commands.
4. Echo the resolved `HOST OWNER/REPO` to the user before writes. Fork vs upstream: a clone of a fork resolves to the **fork**; use `--base ^` / `^N` for the parent.
5. For mutating PR commands never omit the PR number: without it `fj` guesses a PR from the current branch.

## 3. Task router (read only the file you need)

| Task | Read |
|---|---|
| Exact syntax/flags of any command, verification status | [command-reference](references/command-reference.md) |
| Which repo/host/remote does a command hit | [repo-targeting](references/repo-targeting.md) |
| Login, tokens, SSH default, multiple instances | [authentication](references/authentication.md) |
| Repos: view/create/fork/migrate/edit/labels/units/delete | [repository-management](references/repository-management.md) |
| Issues, comments, assignees, dependencies, templates, milestones | [issues](references/issues.md) |
| PR create/view/status/checkout/review/merge/close | [pull-requests](references/pull-requests.md) |
| Releases, assets, tags | [releases-and-tags](references/releases-and-tags.md) |
| Actions runs, dispatch, variables, secrets | [actions](references/actions.md) |
| Wiki read/clone | [wiki](references/wiki.md) |
| Users, SSH/GPG keys, orgs, teams, org labels | [users-and-organizations](references/users-and-organizations.md) |
| git + fj combined flows, forks, multiple remotes | [git-integration](references/git-integration.md) |
| Parsing output, pagination, exit codes, no JSON | [output-and-automation](references/output-and-automation.md) |
| An error message | [troubleshooting](references/troubleshooting.md) |
| Risk tiers, confirmations, what fj cannot do | [safety](references/safety.md) |

## 4. Most common workflows (condensed)

Read-only discovery:
```bash
fj -H HOST repo view OWNER/REPO
fj -H HOST issue search -r OWNER/REPO "query" --state all      # 25 per page; add --all or -p N
fj -H HOST issue view OWNER/REPO#12 ; fj -H HOST issue view OWNER/REPO#12 comments
fj -H HOST pr search -r OWNER/REPO --state open
fj -H HOST pr view OWNER/REPO#7 ; fj -H HOST pr view OWNER/REPO#7 diff ; fj -H HOST pr view OWNER/REPO#7 files
fj -H HOST pr status OWNER/REPO#7                              # mergeable + CI contexts
```
Create an issue (body inline; labels/assignees are separate calls; output goes to stderr):
```bash
fj -H HOST issue create -r OWNER/REPO "Title" --body "Text" --no-template 2>&1   # prints: created issue #N: Title
fj -H HOST issue edit OWNER/REPO#N labels --add bug
fj -H HOST issue assign OWNER/REPO#N alice
```
Open a PR from the current branch (branch must be pushed with upstream set):
```bash
git push -u origin "$(git branch --show-current)"
fj -H HOST pr create -r OWNER/REPO "Title" --body-file /tmp/pr-body.md --base main   # or --autofill
fj -H HOST pr status OWNER/REPO#N --wait
```
Merge (pre-checks mandatory, see [pull-requests](references/pull-requests.md)): `pr view` -> state Open, `pr status` -> "Can be merged" and all contexts success/skipped, `pr review` -> no unresolved changes-requested, user approval -> `fj -H HOST pr merge OWNER/REPO#N --method squash --delete`, then re-check with `pr view` (state Merged).
Release:
```bash
fj -H HOST release create -r OWNER/REPO "v1.2.0" --create-tag=v1.2.0 --branch main --body "Notes" --attach dist/app.tar.gz
fj -H HOST release view -r OWNER/REPO "v1.2.0"
```
Run CI by hand: `fj -H HOST actions dispatch -r OWNER/REPO ci.yml main -I key=value`; list runs: `fj -H HOST actions tasks -r OWNER/REPO`.

## 5. Verify every write

| After | Verify with |
|---|---|
| issue create/edit/close/assign | `issue view OWNER/REPO#N` (state, labels via view; assignees via `view N assignees`) |
| PR create/edit/close/merge | `pr view OWNER/REPO#N` (Open/Draft/Closed/Merged), `pr status` |
| label/milestone changes | `repo labels OWNER/REPO view`, `milestone search --state all` |
| release/tag/asset | `release view NAME`, `release list`, `tag view NAME` |
| repo edit/units | `repo view OWNER/REPO` |
| variables/secrets | `actions variables list`, `actions secrets list` (values of secrets are never shown) |
| delete (anything) | the corresponding `view`/`list` now returns `not found` / no entry |

## 6. Limits to know up front

No JSON/`--format`; no raw API passthrough; no PR review submission (approve/request-changes/inline comments); no Actions logs/cancel/re-run; no wiki editing (clone + git); no `issue list` by custom sort; PR/issue comment indexes are 0-based positions, not IDs. Details and workarounds in [safety](references/safety.md) section "What fj cannot do".

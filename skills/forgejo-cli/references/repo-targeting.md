# Which repo and which instance will `fj` touch?

Source: `RepoInfo::get_current` in `src/repo.rs` (v0.7.0). Scenarios marked **[V]** were reproduced in temp git repos with read-only commands.

## 1. The four selectors

| Selector | Type | Meaning | Where accepted |
|---|---|---|---|
| `-H, --host HOST` | global | Forgejo instance. `git.example.com`, `https://git.example.com`, `http://localhost:3000` (plain-HTTP and ports need the scheme: `localhost:3000` without scheme is read as `https://localhost:3000/`). A sub-path install (`https://example.com/forgejo`) is supported | every command |
| `-r, --repo REPO` | option | repo as `owner/name`, `host/owner/name`, `https://host/owner/name` (`.git` suffix tolerated). An issue/PR **id** can carry it: `owner/repo#N` | `issue create/search/templates`, `pr create/search`, `milestone`, `wiki`, `actions`, `release`, `tag` (group-level, any position) |
| `REPO` positional | argument | same format as `-r` | `repo` subcommands, `repo labels/edit/units [REPO] <sub>` |
| `-R, --remote NAME` | option | **name of a local git remote** (`origin`). Never a repo, never a URL | see placement table |
| `-C, --cwd DIR` | global | change directory first; git detection uses it | every command |
| `-r` on `whoami` / `repo create` / `org repo create` | option | **remote name** (lowercase!) - `whoami -r origin`; `repo create -r NAME` = name of the remote to add | those commands only |

### Placement of `-R/--remote` and `-r/--repo`

| Group | `-R` | `-r` | PR/issue id |
|---|---|---|---|
| `issue` | any position (global in group) | only on `create`, `search`, `templates` | positional `ID` |
| `pr` | **before** the subcommand only: `fj pr -R up view 3` | only on `create`, `search` | positional `[ID]` (optional), but `-p/--pr ID` for `assign/unassign/depend/block` |
| `milestone`, `wiki`, `actions`, `tag`, `release` (+ `release asset`) | any position | any position | n/a |
| `repo` | `-R` on `fork view readme star unstar star-status watch unwatch watch-status browse` | n/a (positional `REPO`) | n/a |
| `repo clone/delete/edit/labels/units/migrate/create` | not available | n/a | n/a |
| `user`, `org` | before the subcommand only | n/a | n/a |
| `auth` | n/a | n/a | n/a |

`fj pr view -R origin 3` -> `error: unexpected argument '-R' found` (exit 2) **[V]**; `fj pr -R origin view 3` works.

## 2. Resolution algorithm

Inputs: `host` (`-H`), `repo` (from `-r`/positional/id), `remote` (`-R`).

1. **Git remote candidate** (only if cwd is inside a git repo; if `-R` is given outside git -> error `remote specified but no git repo found`). First match wins:
   1. `-R name`
   2. the repo has exactly **one** remote
   3. the current branch's upstream remote - but if `-H` is given, only when that remote's host equals `-H`
   4. (with `-H`) the first remote whose URL host (and path prefix) equals `-H`
   The chosen remote's URL gives `remote_url` (host) and `remote_repo` (`owner/name`, `.git` stripped; ssh/scp URLs and `~/.ssh/config` HostName aliases are handled; scheme becomes https and the username is dropped. In v0.7.0 an ssh **port is kept** (`ssh://git@h:2222/o/r` -> `https://h:2222`; stripping it was fixed only on main), so SSH remotes on non-standard ports need explicit `-H`/`-r`).
   Needs a commit on HEAD: a repo without commits fails with `reference 'refs/heads/main' not found ... UnbornBranch` **[V]**.
2. **Combine** (this is the source's own truth table):

| `repo` given | `-H` | remote | host used | repo used |
|---|---|---|---|---|
| `host/owner/name` | any | any | the host inside `repo` (`-H` ignored) | repo |
| `owner/name` | yes | any | `-H` | repo |
| `owner/name` | no | found | remote's host | repo |
| `owner/name` | no | none | **error** `no host` | - |
| none | yes | `-R` given | remote's host | remote's repo |
| none | yes | auto-found, same host as `-H` | `-H` | remote's repo |
| none | yes | auto-found, different host | `-H` | **none** (repo-needing commands then fail) |
| none | yes | none | `-H` | none |
| none | no | found | remote's host | remote's repo |
| none | no | none | `$FJ_FALLBACK_HOST` if set, else **error** `no repo info specified` | none |

3. The host's credentials are looked up by `host[/path]` in the local key file; no match -> anonymous requests.
4. `fj` **does not verify the remote is a Forgejo server**. A `github.com` remote yields `unexpected status code 410 Gone` **[V]**.

Observed scenarios **[V]** (remote `origin` = Forgejo host `H`, `gh` = github.com):

| Setup | Command | Result |
|---|---|---|
| only `origin` | `fj repo view` | works |
| `origin` + `gh`, no upstream | `fj repo view` | `no repo info specified` |
| same | `fj -H H repo view` | works (matched remote by host) |
| same | `fj repo view -R gh` | `410 Gone` |
| upstream = `gh` | `fj repo view` | `410 Gone` (!) |
| upstream = `gh` | `fj -H H repo view` | works (upstream ignored: host differs, falls back to host match) |
| no remote at all | `fj repo view -R origin` | `no repo info specified` |
| outside git | `fj whoami` | `could not find host, try specifying with --host` |
| outside git | `fj pr view H/owner/name#6` | works (host inside id) |

## 3. Choice table for agents

| Situation | Use |
|---|---|
| Know instance + repo (always the case after step 1 of the algorithm in SKILL.md) | `fj -H HOST issue view OWNER/REPO#N`, `fj -H HOST pr view OWNER/REPO#N`, `fj -H HOST release list -r OWNER/REPO`, `fj repo view HOST/OWNER/REPO` |
| Inside a clone with one Forgejo remote, read-only task | omit selectors |
| Several remotes (origin = fork, upstream = parent) | `-R upstream` (placement table!) or `-H HOST` plus explicit `owner/repo`; to act on the **parent** from a fork: `--base ^` (pr create), `^N` (pr checkout), or `PARENT_OWNER/REPO#N` |
| Remote on GitHub/GitLab | never auto-detect; pass `-H FORGEJO_HOST` and explicit repo |
| Not in a git repo | `-H` + explicit repo every time (or `FJ_FALLBACK_HOST` is a user-level choice; do not set it yourself) |
| Operate on a different instance than the clone's | `-H OTHER_HOST` + explicit `owner/repo` (a remote on another host is discarded, see table) |
| `repo fork HOST/o/n` with `-H` of another host | error `conflicting hosts` |

## 4. Fork gotcha

A clone of a fork (`origin` = your fork) resolves to **your fork**. `fj issue create`, `pr view 12`, `release list` all hit the fork. For upstream issues use `fj -H HOST issue ... UPSTREAM_OWNER/REPO#N`. `fj repo clone` of a fork adds an `upstream` remote automatically.

## 5. Pre-write checklist (copy into your reasoning)

1. Host = ______ (in `fj auth list`: yes/no)
2. Repo = ______ / ______ (explicit in the command: yes/no)
3. Remote used (if any) = ______ (not GitHub: yes/no)
4. Object id(s) = ______ (explicit number: yes/no)
5. User approved this exact write: yes/no

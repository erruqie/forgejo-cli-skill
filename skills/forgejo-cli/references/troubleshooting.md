# Troubleshooting

Messages marked **[V]** were produced in this research; others come from the v0.7.0 source.

| Message / symptom | Cause | Fix |
|---|---|---|
| `Error: could not find host, try specifying with --host` + `no repo info specified` **[V]** | not in a git repo with a usable remote; or several remotes and no upstream | `-H HOST` + explicit `-r OWNER/REPO` / `OWNER/REPO#N`; or `-R remote` (mind placement) |
| `no host given` (repo as `owner/name`, no host anywhere) | `-r owner/name` outside git without `-H` | add `-H HOST` |
| `unexpected status code 410 Gone` **[V]** | remote/host is GitHub (or another non-Forgejo site) | stop; use the Forgejo host explicitly (`-H`) |
| `unexpected status code 404/…` other | wrong base path (instance under a sub-path) or not a Forgejo | check `-H https://host/subpath` |
| `unauthorized: token is required` **[V]** | no login for this host | `fj auth list`; user runs `auth login`/`add-token` |
| `not found: The target couldn't be found.` **[V]** | repo/page/user missing, **or private and anonymous**, or feature unit disabled (wiki, Actions) | check spelling, `fj whoami -H HOST`, `repo view`; enable unit if owner agrees |
| `not found: GetUserByName` **[V]** | owner (user/org) doesn't exist | fix `owner` |
| `not found: IsErrIssueNotExist` **[V]** | no issue/PR with that number in that repo | verify repo and number |
| `error: invalid value 'acme/bot#abc' for '<ID>'` (exit 2) **[V]** | id grammar: `N`, `owner/repo#N`, `host/owner/repo#N` | fix id |
| `error: invalid value 'bot' for '[NAME]': repo name should be in the format [HOST/]OWNER/NAME` **[V]** | bare repo name where `owner/name` needed | add owner |
| `error: unexpected argument '-R' found` (exit 2) **[V]** | `-R` placed after `pr`/`user`/`org` subcommand | move it before the subcommand |
| `reference 'refs/heads/main' not found; code=UnbornBranch` **[V]** | auto-detection ran in a repo with no commits | make a commit or pass `-H` + repo |
| `remote specified but no git repo found` | `-R` outside git | use `-C DIR` or drop `-R` |
| `could not guess pull request number, please specify` + `config value 'branch.X.merge' was not found` **[V]** | PR id omitted and branch has no upstream | pass `OWNER/REPO#N` |
| `config value 'branch.X.remote' was not found` **[V, on pr create]** | branch not pushed with upstream | `git push -u origin BRANCH` |
| `cannot create pull request across instances` | branch's remote host ≠ target repo host | use a remote on the same instance, or `--head` |
| `title is required` | `pr create` without title and without `--autofill` | add title |
| `HEAD is not on branch, can't guess head branch` | detached HEAD | `git switch BRANCH` or `--head` |
| `Cannot checkout PR; working directory has uncommitted changes` **[V]** | tracked modifications | commit/stash (untracked files do not block) |
| `server requires authentication that we do not support; class=Http` **[V]** | git over HTTPS without credentials (fj token isn't used by git) | credential helper, or `-S` SSH / `auth use-ssh` |
| `invalid or unknown remote ssh hostkey` | `known_hosts` lacks the host | `ssh-keyscan -H HOST >> ~/.ssh/known_hosts` |
| `pr checkout only works if the current directory is a git repo` | outside git | `cd` to the clone / `-C` |
| `... requires using a template. Please choose one with --template` | repo forbids blank issues | `issue templates` then `--template NAME` |
| `... uses issue templates ... or use --no-template` | repo has templates | choose `--template` or `--no-template` |
| `must select tag with --tag or --create-tag` / `--tag and --create-tag are mutually exclusive` | release create flags | pick exactly one |
| `could not find release NAME` | release lookup is by exact **name**, not tag | `release list`; or `--by-tag` for view/delete |
| `asset not found` | exact asset name needed | `release view NAME` |
| `Input argument does not contain a '=' character!` | `actions dispatch -I` format | `-I key=value` |
| variable `already exists` | `variables create` w/o `--force` | add `--force` after confirming overwrite |
| `unable to locate editor` / editor exited unsuccessfully | value omitted and `$EDITOR` unset/failing | pass the value inline/`--body-file` |
| command "worked" but body empty | `EDITOR=true` no-op submitted empty text | always pass body; verify with `view` |
| `'x' doesn't exist` after `edit labels` (exit 0) | unknown label name | `repo labels REPO view`; create label first |
| `Could not find the specified milestone` | substring lookup had no hit | `milestone search --state all` |
| `rebase does not support commit title` (or ff-only/manual) | `pr merge --title` with such method | drop `--title` |
| `Page N out of T pages ... (0 issues)` | requested page beyond the end | stop paging |
| output shows `Ghost` as author | deleted/anonymized user | informational |
| `Error: reading file ...` | `--body-file` path wrong | check path |
| TLS errors | system TLS backend (Homebrew build) / proxy | check corporate CA / `SSL_CERT_FILE` [INFERENCE] |
| 429 / rate limited | server throttling | back off, narrow queries [INFERENCE] |

## Diagnostic sequence

```bash
fj version -v ; which fj
fj auth list
git remote -v ; git branch -vv        # inside the clone
fj -H HOST whoami
fj -H HOST repo view OWNER/REPO       # can I see it at all?
fj <group> <cmd> --help               # exact syntax of the installed build
```
If the same command works with an explicit `-H HOST ... OWNER/REPO` but not without, the problem is auto-detection ([repo-targeting](repo-targeting.md)).

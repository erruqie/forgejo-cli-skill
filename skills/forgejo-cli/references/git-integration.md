# git and fj together

## Division of labour

| Need | Tool |
|---|---|
| local branches, commits, rebase, merge, conflicts, stash, diff/log/blame, local tags | `git` |
| push/pull/fetch code | `git push`, `git fetch` (fj never pushes except `repo create --push` and `pr create --agit`) |
| issue/PR/label/milestone/release/Actions/org/team/user objects on the server | `fj` |
| PR diff of what the server sees | `fj pr view N diff` (or `git diff BASE...HEAD` locally after `pr checkout`) |
| edit a wiki | `fj wiki clone` + git |
| reopen an issue/PR, submit a formal review, read CI logs | neither: web UI or raw API (see [safety](safety.md)) |
| create an issue branch | `git switch -c fix/N-short-title` (fj has no branch command) |

## Git config fj depends on

`pr create` and PR auto-detection read `branch.<name>.remote` and `branch.<name>.merge` (set by `git push -u`); remote resolution reads `git remote -v` and the upstream (see [repo-targeting](repo-targeting.md)). fj does not change git config, except: `repo create --remote/--push` (adds a remote, sets upstream), `repo clone` of a fork (adds `upstream` remote), and `pr create --agit` when answered "yes" at its prompt (sets `push.default=upstream`, branch merge/remote to `refs/for/...`).

## Flow: PR after a push

```bash
git switch -c fix/42-null-check
# ... edit, test ...
git add -A && git commit -m "fix: guard against null user (#42)"
git push -u origin fix/42-null-check
fj -H HOST pr create -r OWNER/REPO "fix: guard against null user" --body "Closes #42" --base main
fj -H HOST pr status OWNER/REPO#N          # N from the "created pull request #N" line
```
`Closes #42` / `Fixes #42` in the PR description or commit message uses Forgejo's keyword closing on merge (server feature; not verified with fj). Cross-repo references: `OWNER/REPO#42` in text.

## Flow: review someone's PR locally

```bash
fj -H HOST pr view OWNER/REPO#7 ; fj -H HOST pr view OWNER/REPO#7 files ; fj -H HOST pr view OWNER/REPO#7 diff
git status --porcelain                                  # must have no tracked modifications
fj pr checkout 7                                         # in a clone of OWNER/REPO; creates branch pr-HOST-OWNER-7
git log --oneline main..HEAD ; run tests ...
git switch main                                          # leave; delete with git branch -D pr-HOST-OWNER-7 when done
fj -H HOST pr comment OWNER/REPO#7 --body-file review.md
```

## Flow: issue -> branch -> PR -> close

1. `fj issue view OWNER/REPO#42` (understand), 2. `git switch -c fix/42-...`, 3. commits, 4. `git push -u origin ...`, 5. `fj pr create ... --body "Closes #42"`, 6. merge per [pull-requests](pull-requests.md), 7. `fj issue view OWNER/REPO#42` shows Closed if keyword closing is enabled; otherwise `fj issue close OWNER/REPO#42 --with-msg "Fixed in #N"`.
Link without closing: `fj issue depend add OWNER/REPO#42 OWNER/REPO#41` / `block add`. PRs can be targets.

## Multiple remotes / forks

| Situation | Do |
|---|---|
| `origin` = your fork, `upstream` = parent (set by `fj repo clone`) | target the parent explicitly: `fj ... OWNER_UP/REPO#N`, `pr create --base ^`, `pr checkout ^N`; `-R upstream` where allowed (placement rules!) |
| remotes on two Forgejo instances | one `-H HOST` per command; never mix hosts in one command; cross-instance PRs are impossible (`cannot create pull request across instances`) |
| remote on GitHub | fj auto-detection will hit github.com (410). Use `-H` + explicit repo; or work from a different clone |
| mirror remote (read-only) | do not use it as `-R` |
| keeping fork up to date | git: `git fetch upstream && git rebase upstream/main` |

## Releases and tags

Git creates local tags; fj creates server-side tags/releases. Pick one source of truth: either push the tag with git then `fj release create --tag T`, or `fj release create --create-tag=T --branch B`. After either, `git fetch --tags`. Details: [releases-and-tags](releases-and-tags.md).

## Auth for git operations

fj tokens are not used by libgit2/git. Private HTTPS clones/fetches need a git credential helper; or use SSH (`fj auth use-ssh true`, keys in ssh-agent). Failing symptoms: [troubleshooting](troubleshooting.md).

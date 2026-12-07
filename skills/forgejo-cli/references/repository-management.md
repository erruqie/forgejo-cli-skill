# Repository management workflows

Placeholders: `HOST`, `OWNER`, `REPO`. Every write below is **user-approved only**; every command uses the explicit target form. Status of each command: see [command-reference](command-reference.md).

## Find / inspect a repository

- **Goal**: confirm a repo exists and see its state.
- **Pre**: host known and in `fj auth list` (public repos work anonymously).
- **Commands**
  ```bash
  fj -H HOST repo view OWNER/REPO            # name, fork/mirror, description, language, stars/watchers/forks, open issues/PRs/releases, URL
  fj -H HOST repo readme OWNER/REPO
  fj -H HOST user repos OWNER --sort modified   # list a user's repos, 50 per page: --page N   (OWNER must be a user; orgs: fj -H HOST org repo list ORG)
  fj -H HOST org repo list ORG                  # 20 per page: -p N
  ```
  There is no repo *search* command; use `user repos`/`org repo list` and filter text with `grep`.
- **Expected**: first line `OWNER/REPO`; for archived repos a warning line. **[V]** `repo view`, `user repos`.
- **Errors**: `not found: GetUserByName` = the owner does not exist; `not found: The target couldn't be found.` = repo missing or private/anonymous.

## Create a repository (write)

- **Pre**: user asked for it; name, visibility (public default; `-P` for private), account vs org decided.
- **Commands**
  ```bash
  fj -H HOST repo create NAME -d "Description" [-P]                 # under the logged-in user
  fj -H HOST org repo create ORG NAME -d "Description" [-P]         # under an organization
  # inside an existing local repo, also add a remote and push the current branch:
  fj -H HOST repo create NAME -P --remote origin --push [--ssh]
  ```
  `repo create` creates an empty repo with default branch `main`; no README/licence/gitignore. `--push` pushes the *current local branch name* and sets upstream; if your branch is `master`, the new repo's default branch (`main`) stays empty [INFERENCE from source] - rename with `git branch -m main` first. Fails if the remote name exists (choose `--remote other`).
- **Verify**: `fj -H HOST repo view OWNER/NAME`; with `--push`: `git remote -v`, `git status -sb`.
- **Safety**: never create public repos when the user did not say so; for code from a private project default to `-P` and ask.

## Fork (write)

```bash
fj -H HOST repo fork UPSTREAM_OWNER/REPO [--name NEWNAME]      # creates OWNER_YOU/REPO on the same instance; does not clone
fj -H HOST repo clone YOU/REPO                                   # adds an `upstream` remote automatically
```
Verify: `fj -H HOST repo view YOU/REPO` shows `Fork of ...`. Error: conflicting hosts if the host inside the repo arg differs from `-H`.

## Migrate / mirror (write; heavy)

```bash
# git data only from any URL
fj -H HOST repo migrate https://example.com/o/r.git NEWNAME
# GitHub/GitLab/Gitea with issues, PRs, labels, milestones, releases, wiki -> needs source credentials on stdin
printf '%s\n' "$SRC_TOKEN" | fj -H HOST repo migrate https://github.com/o/r NEWNAME -s github -i issues,prs,labels,milestones,releases,wiki -t
# into an organization, as a pull mirror, private
fj -H HOST repo migrate https://example.com/o/r.git ORG/NEWNAME --mirror --private
```
`-i all` = everything; `-i` anything but `lfs` with `-s git` is rejected. `-t` reads one stdin line (token); `-l` reads username then password (discouraged). The new repo's host is the `-H` host. Verify with `repo view`. Errors come from the server (bad URL, no access): read the message.

## Edit description / settings (write)

```bash
fj -H HOST repo edit OWNER/REPO -d "New description" -w https://example.com
fj -H HOST repo edit OWNER/REPO --default-branch main
fj -H HOST repo edit OWNER/REPO -p true            # make private  (-p false = make public: ask first!)
fj -H HOST repo edit OWNER/REPO -a true            # archive (read-only repo); -a false to unarchive
fj -H HOST repo edit OWNER/REPO --name new-name    # rename: URLs change; warn the user
```
Booleans take an explicit `true|false`. Without any flag nothing is sent. Verify with `repo view`.

## Labels (repo-level)

```bash
fj -H HOST repo labels OWNER/REPO view [-a]                      # shows NAME ID description
fj -H HOST repo labels OWNER/REPO create "kind/bug" d73a4a -d "Something is broken" -e   # -e = exclusive within scope `kind/`
fj -H HOST repo labels OWNER/REPO edit "kind/bug" -c ff0000 -n "kind/defect"
fj -H HOST repo labels OWNER/REPO delete "kind/defect"            # no confirm; name or numeric ID
```
The repo goes **before** the subcommand. Colors are 6 hex digits without `#`. Org-wide labels: `fj org label ...` ([users-and-organizations](users-and-organizations.md)). Applying labels to issues/PRs: `issue edit N labels --add NAME`.

## Units (feature toggles)

```bash
fj -H HOST repo units OWNER/REPO issues -e false          # disable issue tracker
fj -H HOST repo units OWNER/REPO wiki -e true --globally-editable false
fj -H HOST repo units OWNER/REPO actions -e true
fj -H HOST repo units OWNER/REPO prs --default-merge-style squash --default-delete-branch-after-merge true --allow-squash-merge true
```
Units: issues, prs, actions, wiki, packages, projects, releases. Disabling a unit hides data but does not delete it. Verify with `repo view` (issue/PR/release counters appear only for enabled units). Changing PR merge options affects `pr merge` defaults for everyone.

## Delete a repository (destructive; mandatory confirmation)

1. State to the user: "I will permanently delete `HOST/OWNER/REPO` (all code, issues, PRs, wiki, releases). Type the full name to confirm." Do not continue without the user writing that exact name in this conversation (this is the *chat* confirmation; fj's own prompt only wants `y`, which you then supply via the pipe in step 3).
2. Show what would be lost: `fj -H HOST repo view OWNER/REPO` and suggest a backup (`git clone --mirror`, or `repo migrate` elsewhere).
3. Run, **with stdin supplied only after step 1**:
   ```bash
   printf 'y\n' | fj repo delete HOST/OWNER/REPO       # full host/owner/name form; prompt: "Are you sure you want to delete OWNER/REPO? (y/N)"
   ```
   Without the pipe (or with `< /dev/null`) the prompt is answered "no" and the command prints a cancellation and **exits 0**.
4. Verify: `fj -H HOST repo view OWNER/REPO` must now fail with `not found`.
- Never delete based on a vague request ("clean up old repos"); list candidates and ask per repo. `repo delete` has no `--force` flag, no dry run, and there is no undo.

## Stars / watch (low risk)

`fj -H HOST repo star OWNER/REPO`, `unstar`, `watch`, `unwatch`, `star-status [--list]`, `watch-status [--list]`; idempotent ("already starred").

## Clone

`fj -H HOST repo clone OWNER/REPO [PATH] [--ssh]` - same as `git clone`, plus the `upstream` remote for forks. HTTPS needs a git credential helper for private repos. In agent sandboxes `git clone URL` is equally fine.

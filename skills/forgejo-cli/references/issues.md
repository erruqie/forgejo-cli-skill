# Issues, comments, dependencies, templates, milestones

Explicit form used everywhere: `fj -H HOST issue <cmd> OWNER/REPO#N`. `N` alone works only when the repo is auto-detected (see [repo-targeting](repo-targeting.md)). PRs share the number space with issues; `issue view N` on a PR prints the PR.

## Find issues

```bash
fj -H HOST issue search -r OWNER/REPO "login bug" --state all          # default state: open; 25 per page
fj -H HOST issue search -r OWNER/REPO -l bug,help-wanted -a alice -c bob -m "v1.0" -p 2
fj -H HOST issue search -r OWNER/REPO --all --state closed              # every page (can be slow/large)
```
Output (minimal mode, verified): first line `Page P out of T pages in total (N issues)` (or `N issues` when T = 1), then `#NUMBER: TITLE (by USER)`. Pages are 1-based (`-p 1` default). `-p` beyond the last page prints an empty page (header still shows the real total, e.g. `Page 999 out of 9 pages in total (0 issues)`) and exits 0 - stop when the page has no `#` lines; read the total from the header of page 1. `-l` takes comma-separated label names, `-m` comma-separated milestone names. The `QUERY` is full-text. PRs are excluded (use `pr search`).

## View details

```bash
fj -H HOST issue view OWNER/REPO#12                 # header, state, labels, body (each body line prefixed "> "), comment count
fj -H HOST issue view OWNER/REPO#12 comments        # every comment
fj -H HOST issue view OWNER/REPO#12 comment 0       # single comment: INDEX IS A 0-BASED POSITION, not the comment id
fj -H HOST issue view OWNER/REPO#12 assignees
```
Labels appear in `view`; there is no command that lists only an issue's labels (for PRs: `pr view ID labels`).

## Create (write)

- **Pre**: repo known; title/body decided; check templates first.
```bash
fj -H HOST issue templates -r OWNER/REPO            # lists template names; last lines say if --no-template is allowed
fj -H HOST issue create -r OWNER/REPO "Title" --body "Body text" --no-template 2>&1
fj -H HOST issue create -r OWNER/REPO "Title" --body-file /tmp/body.md --no-template 2>&1   # `-` = stdin
fj -H HOST issue create -r OWNER/REPO "Title" --template bug_report --body "extra text" 2>&1
fj -H HOST issue create -r OWNER/REPO "Title" --body "..." --no-template --milestone "v1.0" 2>&1
```
- **Result**: `created issue #N: Title` on **stderr** (keep `2>&1` to capture N).
- **Rules**: no `--body` => `$EDITOR` opens. Repos with templates require `--template NAME` or `--no-template`; if the repo forbids blank issues only `--template` works. Form-based (YAML) templates need interactive editing: do not use them from an agent - tell the user, or use `--web` for the user.
- **Labels/assignees are not creation flags**: afterwards run `issue edit N labels --add L` and `issue assign N USER`.
- **Verify**: `fj -H HOST issue view OWNER/REPO#N`.
- **Safety**: do not create duplicates: run `issue search` with the key words first; do not paste secrets/logs with tokens into issue bodies.

## Edit (write)

```bash
fj -H HOST issue edit OWNER/REPO#N title "New title"
fj -H HOST issue edit OWNER/REPO#N body "New body"                 # replaces the entire body; read the old one first with issue view
fj -H HOST issue edit OWNER/REPO#N comment 2 "Corrected text"      # 0-based position; only comments you may edit
fj -H HOST issue edit OWNER/REPO#N labels --add bug --add "prio/high" --rm triage
fj -H HOST issue edit OWNER/REPO#N milestone "v1.0"                # or: milestone --unset
```
Labels: names must already exist (repo or org labels). Unknown names print `'x' doesn't exist` but the command exits 0 and still applies the others - always re-view. Note `--add` is processed first, then `--rm`.

## Comment (write)

```bash
fj -H HOST issue comment OWNER/REPO#N "Text"
fj -H HOST issue comment OWNER/REPO#N --body-file /tmp/comment.md   # or --body-file - with stdin
```
Quote shell metacharacters; use `--body-file` for multi-line text with backticks or `$`. Output: nothing on success - verify with `issue view N comments` (last entry).

## Assign / unassign

```bash
fj -H HOST issue assign OWNER/REPO#N alice bob        # adds to current assignees (usernames lowercased); output counts added/duplicates
fj -H HOST issue unassign OWNER/REPO#N bob
fj -H HOST issue view OWNER/REPO#N assignees          # verify
```

## Close (write)

```bash
fj -H HOST issue close OWNER/REPO#N --with-msg "Fixed in abc123"      # comment then close; -w without text opens editor!
```
No reopen command exists in fj; tell the user to reopen in the web UI (`fj issue browse` opens a browser on their machine). Verify: `issue view` shows `Closed`.

## Dependencies and blockers

Semantics (from the wiki, source-checked): `issue depend add A B` = A **depends on** B (B must be done first). `issue block add A B` = A **blocks** B. Both take multiple targets; targets may be PRs and may live in other repos (`OWNER/REPO#N`).
```bash
fj -H HOST issue depend add OWNER/REPO#12 OWNER/REPO#7 OWNER/OTHER#3
fj -H HOST issue depend list OWNER/REPO#12
fj -H HOST issue block add OWNER/REPO#12 OWNER/REPO#20
fj -H HOST issue block remove OWNER/REPO#12 OWNER/REPO#20
fj -H HOST issue block list OWNER/REPO#12
```
Targets must be on the **same instance** (`OWNER/REPO#N` can name another repo, not another host); the list shows number/title/state without the repo, so match by title. List lines: `NUMBER TITLE state` where state is open/closed/merged/draft. Dependencies must be enabled in the repo (server feature) - otherwise the API returns an error.

## Milestones

`milestone` group: `-R` and `-r` work in any position.
```bash
fj -H HOST milestone search -r OWNER/REPO --state all [--title v1]
fj -H HOST milestone create -r OWNER/REPO --state open --description "Release 1.0" "v1.0"
fj -H HOST milestone view -r OWNER/REPO "v1.0"
fj -H HOST milestone edit -r OWNER/REPO "v1.0" --new-title "v1.0.0" --state closed --description "text"
fj -H HOST milestone delete -r OWNER/REPO "v1.0"
```
- `--state` is mandatory on `create`.
- **Lookup is a case-insensitive substring match and the first hit wins** (VERIFIED: `--title v0` listed all `v0.x.0` milestones; Forgejo source `models/issues/milestone_list.go` uses `BuildCaseInsensitiveLike("name", ...)`). **A purely numeric title (`2026`, `1`) is treated as a milestone ID by fj** (`i64::from_str` first), so it can hit the wrong milestone or 404; such milestones can only be addressed reliably by their real ID. `edit`, `view`, `delete`, `issue edit milestone`, `issue create --milestone`, `pr create --milestone` all resolve the name that way. Before `edit`/`delete`, run `milestone search --title "<name>" --state all`; proceed only if exactly one line is returned, otherwise use the numeric ID from the web UI URL (accepted by every command). IDs are not printed by fj; the ID is the last path segment of the milestone URL in the web UI (`/OWNER/REPO/milestones/ID`). When the wanted name is a prefix of others (`v1.2` vs `v1.2.1`, `v1.20`) the order of hits is server-defined, so **never** use the name: ask the user for the ID (or do the change in the web UI). The same applies to `--milestone` on `issue create`/`pr create` and `issue edit milestone`.
- `milestone delete` has no confirmation and does not delete issues (they lose the milestone). Ask the user first.
- Due dates cannot be set or shown (`due_on` unsupported on create/edit; view shows it when present).

## Templates (read)

`fj -H HOST issue templates -r OWNER/REPO` prints each template as `name - Display name` + description, contact links, then (stderr) whether blank issues are allowed. Use `name` (file name without extension and directory) as `--template`.

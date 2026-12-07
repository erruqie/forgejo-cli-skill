# Pull requests

Explicit form: `fj -H HOST pr <cmd> OWNER/REPO#N`. **Never omit the PR id on a mutating command**: without it fj guesses the PR from the current branch's upstream (`guess_pr`), which may be a different PR than the user means. Exceptions: `pr create` (no id yet), read commands when you deliberately want "my current branch's PR".

`-R` for `pr` must come before the subcommand (`fj pr -R origin view 3`). `assign/unassign/depend/block` take the PR as `-p ID`.

## Find and read

```bash
fj -H HOST pr search -r OWNER/REPO --state open               # 25 per page, -p N / --all; -l label,... -c creator -a assignee -m milestone
fj -H HOST pr view OWNER/REPO#7                                # header: TITLE #N / By USER — Open|Draft|Merged|Closed — +adds -dels / From HEAD into BASE; body; comment count
fj -H HOST pr view OWNER/REPO#7 files                          # "+adds -dels path" per file
fj -H HOST pr view OWNER/REPO#7 commits --oneline
fj -H HOST pr view OWNER/REPO#7 diff                           # unified diff to stdout (`-p`: patch format with commit headers)
fj -H HOST pr view OWNER/REPO#7 comments                       # `comment IDX` is 0-based position
fj -H HOST pr view OWNER/REPO#7 labels | assignees
fj -H HOST pr review OWNER/REPO#7 list -c                      # reviews with inline comments; -a adds stale/dismissed
```
**[V]** search, view (body/comments/labels/assignees/files/commits), review list on a merged PR. Header "Draft" = title starts with `WIP:`.

## CI status and mergeability

```bash
fj -H HOST pr status OWNER/REPO#7
fj -H HOST pr status OWNER/REPO#7 --wait        # blocks until no CI context is pending; wrap in `timeout 1800`
```
Output (open PR): line 1 `Open — Can be merged` | `Open — Merge conflicts` | `Draft — Can't merge draft PR` | `Closed — Reopen to merge`; then one line per commit status: `STATE CONTEXT` with STATE in `success|pending|warning|failure|skipped|error`. Merged PR: `Merged by USER on DATE`.
- **Exit code is 0 even when checks failed.** Parse the lines yourself.
- `--wait` returns as soon as no context is `pending` - including when **no statuses exist yet** (CI not started/not configured). If you expect CI, loop with your own cap, e.g. `for i in $(seq 1 60); do out=$(fj -H HOST pr status ID); echo "$out" | sed -n '2,$p' | grep -q . && break; sleep 20; done` (then check no `pending` remains, else wait again), and cross-check with `actions tasks`. If nothing ever appears, report "no CI contexts".
- Repos with branch protection may also require approvals that `pr status` does not show; check `pr review ... list`.

## Create a PR from the current branch (write)

- **Pre**: commits exist; branch pushed **with upstream**: `git push -u origin BRANCH`. `pr create` derives the head from `branch.<name>.remote/merge`; without them it fails with `config value 'branch.X.remote' was not found` **[V, error path]**. The local branch's remote must be on the same instance as the target repo, otherwise `cannot create pull request across instances`.
- **Head remote**: the head branch comes from the *current branch's* tracking config, not from `-r`/`-H`. With several remotes push to the **Forgejo** one (`git push -u forge BRANCH`), never to a GitHub mirror, and verify `git rev-parse --abbrev-ref @{u}` shows it.
- **Commands**
  ```bash
  git push -u origin "$(git branch --show-current)"
  fj -H HOST pr create -r OWNER/REPO "Title" --body-file /tmp/pr.md                 # base = repo default branch
  fj -H HOST pr create -r OWNER/REPO "Title" --body "Text" --base develop
  fj -H HOST pr create -r OWNER/REPO --autofill                                      # title/body from commits (1 commit: its message; else branch name + list)
  fj -H HOST pr create -r OWNER/REPO "WIP: Title" --body "..."                       # draft
  fj -H HOST pr create -r OWNER/REPO "Title" --head feature/x --base main --body "…" # explicit head branch name (same repo)
  # from a fork to the upstream repo (run in the fork clone):
  fj -H HOST pr create "Title" --base ^ --body "…"                                  # `--base ^main` to name the branch
  # without pushing a branch (AGit): pushes HEAD to refs/for/BASE
  fj -H HOST pr create "Title" --agit --body "…" < /dev/null
  ```
- **Rules**: title required unless `--autofill`; no `--body`/`--body-file`/`--autofill` => editor opens. `--web` opens a browser (not for agents). A PR template in `.forgejo|.gitea|.github|docs/pull_request_template.{md,yml,yaml}` makes `title` mandatory and wraps the body. There are **no flags for labels, assignees, reviewers**: add them afterwards (below). With `--milestone`, the name lookup is substring/first-hit.
- **Result**: `created pull request #N: Title` (stdout). AGit prints `created pull request: Title` and may then ask a y/N question about git config: closing stdin answers "no".
- **Verify**: `fj -H HOST pr view OWNER/REPO#N` -> state Open/Draft, `From BRANCH into BASE` as intended; `pr status`.
- **Errors**: `title is required`; `HEAD is not on branch`; template/`ref` issues; 409/`pull request already exists` from the server (search first: `pr search -r OWNER/REPO --state open`, then `pr view` the existing one).

## After creating: metadata (write)

```bash
fj -H HOST pr edit OWNER/REPO#N labels --add enhancement
fj -H HOST pr edit OWNER/REPO#N title "New title"
fj -H HOST pr edit OWNER/REPO#N body "New body"         # replaces whole body; --body-file is not available here, pass text (read old via pr view first)
fj -H HOST pr edit OWNER/REPO#N milestone "v1.0"
fj -H HOST pr assign -p OWNER/REPO#N alice
fj -H HOST pr review OWNER/REPO#N request bob carol -t reviewers-team
fj -H HOST pr comment OWNER/REPO#N --body-file /tmp/comment.md
```
Un-draft: edit the title removing `WIP: ` (`pr edit ID title "Real title"`); `pr wip/unwip` exist only on unreleased main.

## Check out a PR locally for review

```bash
git status --porcelain                         # tracked changes block the checkout; commit/stash first
fj pr checkout 7                               # cwd must be a clone of the target repo (remote auto-detection; with several remotes: `fj -H HOST pr -R forge checkout 7`, -R before the subcommand); `^7` = PR on the parent of a fork
fj pr checkout 7 --branch-name review/pr-7     # name the local branch
git log --oneline BASE..HEAD ; git diff BASE...HEAD    # analysis with git
git switch -                                   # go back (git stash pop if you stashed; delete the review branch: git branch -D pr-HOST-OWNER-7)
```
Creates or force-updates the local branch (default name `pr-HOST-OWNER-N`, e.g. `pr-git.example.com-alice-7`), fetching `pull/7/head` anonymously over the repo's HTTPS (git credentials) or SSH (`-S`). No remote is added, no upstream is set. For read-only review you rarely need a checkout: `pr view N diff`, `files`, `commits` suffice. **[V]** dirty-tree refusal: `Cannot checkout PR; working directory has uncommitted changes` (untracked files do not block).

## Review

`fj` can **list** reviews/inline comments and **request** reviewers; it cannot approve, request changes, or post inline/line comments. For an agent-written review: post a normal comment with `pr comment OWNER/REPO#N --body-file review.md` (state clearly that it is a comment, not a formal review), or hand the user the link (`https://HOST/OWNER/REPO/pulls/N/files`). Do not fake approvals.

## Merge (write; mandatory pre-checks)

fj does **not** check CI, approvals, conflicts, or confirm. You must:

1. `fj -H HOST pr view OWNER/REPO#N` -> state is `Open` (not Draft/Closed/Merged); base branch is the intended one; read the title/body.
2. `fj -H HOST pr status OWNER/REPO#N --wait` (under `timeout`) then re-run without `--wait` -> `Can be merged` and every context `success` or `skipped` (any `failure|error|warning|pending` = stop and report; no contexts at all = say so explicitly).
3. `fj -H HOST pr review OWNER/REPO#N list` -> no outstanding `Changes requested`; required approvals present (if the repo needs them).
4. Check the user's merge preference: `--method merge|rebase|rebase-merge|squash|manual|fast-forward-only`; default is the repo's default style (see `repo units REPO prs --help`; server decides). `--title` is invalid for rebase/ff-only/manual. `--delete` removes the head branch on the server (ask; not for long-lived branches).
5. Get explicit user approval naming `OWNER/REPO#N`, method, and branch deletion. A user message like "merge it with squash and delete the branch" is enough only if it unambiguously identifies this PR (you just created/discussed it); otherwise restate the target in one sentence and ask once. Squash-title conventions: ask or follow the repo's recent merged titles (`pr search --state closed`), do not invent.
6. Run: `fj -H HOST pr merge OWNER/REPO#N --method squash --title "feat: x (#N)" --message "Details" --delete`
   Output: `Merged PR #N "TITLE" into `BASE``.
7. Verify: `fj -H HOST pr view OWNER/REPO#N` shows `Merged`; then locally (use the Forgejo remote's name when there are several) `git fetch REMOTE --prune && git switch main && git pull --ff-only REMOTE main`. After a squash/rebase merge `git branch -d BRANCH` refuses (history differs): `git branch -D BRANCH` once you verified the PR is Merged.
- Errors come from the server (not mergeable, checks required, etc.): report verbatim; never retry with a different method to "get around" protections.
- `-m/--message` without a value opens the editor - always give a value or omit the flag (default `Reviewed-on: URL`).

## Close without merging (write)

`fj -H HOST pr close OWNER/REPO#N --with-msg "Superseded by #12"`; verify `Closed`. No reopen command.

## Dependencies / blockers

`fj -H HOST pr depend add -p OWNER/REPO#N OWNER/REPO#12`, `pr depend list -p ID`, `pr block add|remove|list -p ID TARGET...` - same semantics as issues.

## Fork-based flow summary

| Step | Command |
|---|---|
| fork & clone | `fj repo fork UP/REPO` then `fj repo clone ME/REPO` |
| branch, commit, push | `git switch -c fix; git commit; git push -u origin fix` |
| PR to upstream | `fj pr create --base ^ "Title" --body "..."` |
| see upstream PR | `fj pr view UP/REPO#N` |
| review a PR from the upstream list | `fj pr checkout ^N` |

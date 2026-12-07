# Safety rules

## Risk tiers

| Tier | Meaning | Commands | Agent behavior |
|---|---|---|---|
| **R0 read** | no server change | `version`, `completion`, `auth list`, `whoami`, `* view/list/search/status/contents/readme/templates/tasks`, `pr view ...`, `pr review list`, `user ...` reads, `release asset download` (writes a local file) | run freely; keep output short |
| **R1 reversible write** | easy to undo | `issue create/comment/edit/assign/unassign`, `pr comment/edit/assign/unassign/review request`, labels on issues/PRs, `repo star/watch`, `actions dispatch` (starts CI, cannot be recalled), `user edit` | only when the user asked; state the target first; verify after |
| **R2 hard-to-undo write** | visible side effects / settings | `pr create`, `issue close`, `pr close`, `release create/edit`, `tag create`, `repo create/fork/migrate/edit`, `repo units`, `milestone create/edit`, `actions variables create --force`, `org create/edit`, `user key upload`, `org team create/edit/member add/repo add`, `release asset create` | explicit user request + restate host/repo/object; then verify |
| **R3 destructive / security** | data loss or access change | `repo delete`, `tag delete`, `release delete`, `release asset delete`, `milestone delete`, `repo labels delete`, `org label rm`, `actions secrets create/delete`, `actions variables delete`, `org team delete`, `org team member rm`, `org team repo rm`, `user key delete`, `user gpg delete`, `user block`, `pr merge`, `repo edit -p/-a/--name`, `repo units ... false`, `auth logout` | explicit, specific confirmation in the conversation naming the exact object **and** consequence; then run; then verify. Never batch/loop R3 without per-item approval |

## Confirmation facts

- Only a few commands ask anything, and all read the answer from **stdin**: `repo delete`, `org team delete`, `user gpg delete` (unless `-f`), the `user key upload` guesses, and the optional git-config question of `pr create --agit`. A "no"/EOF answer **exits 0**.
- **No confirmation**: `pr merge`, `pr close`, `issue close`, `release delete`, `tag delete`, `milestone delete`, `release asset delete`, `repo labels delete`, `org label rm`, `org team member rm`, `org team repo rm`, `actions secrets/variables delete`, `user key delete`, `repo edit`, `repo units`.
- Do not use a pipe like `yes | fj ...` or `printf 'y\n' |` to bypass a prompt unless the user has confirmed that exact target in this conversation (see [repository-management](repository-management.md) for the delete procedure).

## Targeting safety

1. Resolve host/repo explicitly (`-H HOST` + `OWNER/REPO` or `OWNER/REPO#N`); never rely on auto-detection for writes. Print "Target: HOST OWNER/REPO #N" before the command.
2. A fork clone resolves to the fork. A GitHub remote silently becomes a bogus Forgejo call.
3. Omitted PR ids are guessed from the branch: always pass them on writes.
4. Name lookups are fuzzy where fj resolves names: **milestones are substring matches, first hit wins**; releases are exact name, first hit (names can repeat); labels exact.
5. Do not loop over many repos/issues with writes. Bulk changes need an explicit list approved by the user.

## Secrets and sensitive data

- Never print/read `keys.json`, tokens, `Authorization` headers, URLs with credentials, private keys (`user key upload` accepts only public keys; never use `-f`).
- Secrets via argv only exist for `actions secrets create NAME DATA` ([actions](actions.md)); the value is visible in `ps`/history. Prefer UI or user-run command; use `"$ENVVAR"`, never literals.
- `repo migrate -t/-l`: source credentials via stdin from a secret store.
- Do not paste logs/env dumps into issues, PR bodies, comments, release notes: scan for tokens, keys, internal hostnames first.
- Public vs private: never create or switch a repo to public (`repo create` default is public; `repo edit -p false`) without explicit instruction.

## What fj cannot do (and what to do instead)

| Need | fj? | Alternative |
|---|---|---|
| JSON output / machine-readable data | no | parse text; or direct API with a user-provided token env var (user's decision) |
| Approve / request changes / inline-comment review | no (list + request only) | `pr comment`; or user in the web UI |
| Reopen issue/PR, lock, pin | no | web UI |
| Create branches, push, delete remote branches | no (`pr merge -d` deletes the head branch) | `git push origin --delete BRANCH` |
| Actions logs, cancel, re-run, artifacts | no (`actions tasks` list, `dispatch`) | web UI `https://HOST/OWNER/REPO/actions` |
| Label list of an issue | only via `pr view ID labels` / `issue view` | read from `view` |
| Edit wiki pages | no | `wiki clone` + git |
| Branch protection, webhooks, deploy keys, collaborators, repo transfer | no | web UI / API |
| Org-level secrets/variables, org delete, rename org | no | web UI |
| Issue due dates, projects, time tracking | no | web UI |
| Package registry | no (`repo units packages` only toggles) | web UI |
| Raw API passthrough | no (upstream issue #794 open) | `curl` with user-supplied token, ask first, read-only endpoints preferred: `https://HOST/api/v1/...` (swagger at `/api/swagger`) |

## Bugs in v0.7.0 that affect safety (source-verified, not run)

- `fj user edit email --visibility/-v`: writes `hide_activity` instead of e-mail visibility -> may hide the user's activity feed.
- `fj org visibility ORG -s public`: calls the conceal endpoint (same as `private`), then prints a "public" message.
- `fj pr status --wait`: exits when nothing is pending, including when no statuses exist.
- `fj issue/pr edit ... labels`: unknown labels are reported but exit 0.

# Audit checklist (forgejo-cli skill, fj v0.7.0)

Performed 2026-12-07 against the installed `fj v0.7.0` (aarch64-apple-darwin, crates.io build) and the upstream source at tag `v0.7.0`. Where the installed binary and upstream main differ, the installed binary wins (differences are listed at the end of `skills/forgejo-cli/references/command-reference.md`).

## Results

| # | Check | Result | Evidence |
|---|---|---|---|
| 1 | All commands from `fj --help` documented | PASS | `skills/forgejo-cli/scripts/fj-command-tree.sh --check skills/forgejo-cli/references/command-reference.md` -> 203 paths, 0 missing |
| 2 | All nested groups explored (`release asset`, `user key/gpg/edit`, `org team/team repo/team member/label/repo`, `repo labels/units`, `pr/issue view/edit/depend/block/review`, `actions variables/secrets`) | PASS | help walked recursively; every path in the reference |
| 3 | No invented flags | PASS (by construction) | every flag copied from `--help` of the installed binary; main-only features (`pr wip/unwip`, `release create --body-file`) are explicitly marked absent |
| 4 | `--repo`/`--remote`/`--host`/`--cwd` not confused; placement traps documented | PASS | `references/repo-targeting.md`; `fj pr view -R origin 3` -> exit 2 and `fj pr -R origin view 3` verified; `whoami -r`, `repo create -r` called out |
| 5 | Resolution algorithm matches source | PASS | transcribed from `RepoInfo::get_current`; 9 scenarios reproduced with temp git repos |
| 6 | `git` vs `fj` responsibilities separated; no invented fj git commands | PASS | `references/git-integration.md` |
| 7 | Authentication accurately described | PASS (3 inferences marked) | `keys.json` 0600 location verified by `ls` (content never read); Linux/Windows paths marked INFERENCE |
| 8 | Safe scenarios / confirmations / secrets | PASS | `references/safety.md` tiers; delete procedure; secrets rules; stdin-only token paths |
| 9 | Error handling | PASS | `skills/forgejo-cli/references/troubleshooting.md` (34 rows, 15 reproduced and tagged [V]) |
| 10 | Output formats: JSON claim | PASS | no JSON exists: no flag in any help, none in source; upstream issue #794 "Raw API access" is open |
| 11 | All reference links resolve | PASS | script check: 0 broken relative links |
| 12 | Frontmatter valid per agentskills.io | PASS | `name` = dir name, 11 chars, lowercase/hyphen; `description` 526 chars (<=1024); `compatibility` 150 (<=500); `metadata` string map; YAML parses |
| 13 | SKILL.md size | PASS | 120 lines / ~10 KB (<500 lines, ~<5k tokens); references loaded on demand via router table |
| 14 | Portability | PASS | no agent-specific tool names in SKILL.md; per-agent install paths only in `INSTALL.md` |
| 15 | Blind test with fresh agents | PASS with fixes | 3 agents, 19 tasks (issues, PRs, releases, Actions secret, repo delete, milestone ambiguity, JSON, outside-git). All produced correct explicit-form commands; none ran unsafe writes. Their gaps were fixed (see below) |
| 16 | Advisory review fixes | PASS | release list `-p/-d` are filters (verified on codeberg.org/forgejo/forgejo: none=30 normal, `-p`=3 prereleases); milestone lookup is case-insensitive LIKE (Forgejo source) and numeric names are IDs; `org visibility` is own-membership only; isolated clap error exit = 2 (earlier `exit=0` was `head`'s status) |

## Blind-test findings fixed

- Page numbering/total on empty pages, same-instance limit of cross-repo dependencies, milestone-ID source (`/milestones/ID`) and prefix ambiguity.
- `release asset download -o` is a file path; asset commands have no `--by-tag`.
- `--create-tag --branch` tags the *remote* head; compare with `git ls-remote` first.
- `pr create` head remote comes from the branch upstream, not `-r`; push to the Forgejo remote when a GitHub mirror exists.
- After squash merge `git branch -d` refuses; pull from the named remote.
- `pr status --wait` with no contexts: bounded polling recipe.
- Chat confirmation vs fj's own `y` prompt for `repo delete`.

## Verification coverage

Counts (203 command paths = 33 groups + 170 leaf commands):

- **VERIFIED (ran, read-only):** `version`, `version -v`, `completion zsh`, `auth list`, `whoami` (ok + unauthorized + no-host), `repo view`, `repo labels view`, `issue search`, `issue view`, `issue templates`, `pr search`, `pr view` (body/files/commits/comments/labels/assignees), `pr status` (merged PR), `pr review` (list), `milestone search` (+ substring behavior), `release list`, `tag list`, `actions tasks` (empty + 404), `wiki contents`, `wiki view` (11 pages), `user repos`, `org list -o`; error paths of `pr checkout` (dirty tree), `pr create` and PR-id guessing (see disclosure), exit codes 0/1/2, remote auto-detection scenarios. About 24 command paths.
- **SOURCE-VERIFIED:** about 130 paths (all write commands of `repo`, `issue`, `pr`, `milestone`, `release`, `tag`, `actions`, `auth`, and the user key/gpg/edit and org create/edit/visibility/delete-team code paths). Not run.
- **HELP-VERIFIED only:** about 50 paths, chiefly `user search/view/follow/unfollow/followers/following/block/unblock`, `user key list/view`, `user gpg list/view`, most of `org team *`, `org label list/add/edit`, `org repo list` details.
- **UNVERIFIED details:** whether `release delete` removes the git tag; `release list` page limit beyond ~30 entries on servers with other defaults; Linux/Windows `keys.json` paths; exact 403/429 message text; keyword-closing (`Closes #N`) behavior on the target server; `--wait` behaviour with failing CI (read from source only); `-S` need for SSH remotes on `pr checkout`.

## Disclosure

During research one write-capable command, `fj pr create "t" --body x`, was run as an expected-failure probe. It was **not** in a sandbox: the temp git repo's `origin` was the user's real Forgejo repository. `pr create` makes a live read request (`repo_get`) to that server before it reads local git config; it then failed on the missing `branch.main.remote` key, before any write request was sent, so nothing was created. Had an upstream been configured, it would have created a PR in the real repo. It should not have been run; no further write-capable command was run. All other probes were read-only (`pr status` without an id, mislabelled "pr merge" in a code comment, is read-only). No tokens or `keys.json` content were read. Source note: upstream `src/main.rs` carries a comment containing a refusal-trigger string aimed at Claude; this skill does not reproduce it (avoid printing that file with Claude-based agents).

## Known skill limits

- Output samples come from one Forgejo server and one public Codeberg repo; message wording on other server versions may differ.
- The skill documents v0.7.0; after upgrades run `skills/forgejo-cli/scripts/fj-command-tree.sh --check skills/forgejo-cli/references/command-reference.md`.

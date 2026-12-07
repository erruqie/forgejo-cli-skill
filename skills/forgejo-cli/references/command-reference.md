# fj command reference (v0.7.0)

Complete inventory of all 203 command paths of `fj v0.7.0` (33 groups + 170 leaf commands), taken from `fj ... --help` and the v0.7.0 source (`codeberg.org/forgejo-contrib/forgejo-cli`, tag `v0.7.0`). Regenerate the list with `scripts/fj-command-tree.sh`.

**Status legend**
- **V** = VERIFIED: actually run (read-only) in this research, output observed.
- **S** = SOURCE-VERIFIED: implementation read in the v0.7.0 source; not run (writes were deliberately not run).
- **H** = HELP-VERIFIED: only `--help` (+ argument definitions in source); implementation not read in detail.
- **U** = UNVERIFIED detail (marked inline).

**Conventions used below**
- `ID` = `N` | `owner/repo#N` | `host/owner/repo#N` (an *issue id*, also used for PRs). `REPO` = `owner/name` | `host/owner/name` | `https://host/owner/name`.
- Boolean-valued flags written `<true|false>` take an explicit value (`--archived true`). Flags written `[<X>]` take an *optional* value; with no value they open `$EDITOR` (or mean "true" for `--ssh`). **Optional-value flags must be written `--flag=value` or placed after all positionals**, otherwise clap may swallow the next word.
- Every command accepts `-H/--host`, `-C/--cwd`, `-h/--help`. Global `--style fancy|minimal`: placed *before* the subcommand; output is always minimal when stdout is not a TTY.
- "Placement" of `-R`/`-r` differs per group: see [repo-targeting](repo-targeting.md).
- "Prompts/editor" = behavior when the value is omitted. "No confirm" = executes immediately.

## Top level

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj version` | `fj version [-v]` | prints `fj vX.Y.Z`; `-v` adds user agent, build type, target. `--check` exists only in builds with the `update-check` feature (not in the Homebrew/crates build tested) | V |
| `fj completion` | `fj completion <bash\|elvish\|fish\|power-shell\|zsh\|nushell> [--bin-name N]` | prints a shell completion script to stdout | V |
| `fj whoami` | `fj [-H host] whoami [-r remote]` | `-r` = **remote name** here (lowercase). Prints `currently signed into USER@HOST`; error `unauthorized: token is required` if not logged in | V |

## `fj auth` (global opts: `-H`, `-C`)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj auth login` | `fj -H HOST auth login` | OAuth in browser; local callback server on `127.0.0.1:26218`. Only instances with a known client id (built-in list, `~/.config/forgejo-cli/client_ids`, `/etc/fj/client_ids`); otherwise prints a hint to use tokens. Interactive: user must run it | S |
| `fj auth logout` | `fj auth logout <HOST>` | `<HOST>` positional (not `-H`), key as shown by `auth list`. Deletes the local entry only; does not revoke the token server-side | S |
| `fj auth add-token` | `fj -H HOST auth add-token [TOKEN]` | no TOKEN: reads one line from stdin (prompt, **echoed** on a TTY). Refuses if the host already has a login (`logout` first). Alias `add-key` | S |
| `fj auth use-ssh` | `fj -H HOST auth use-ssh [true\|false]` | default SSH for clone/checkout/create on that host; no arg = true. Host must be logged in | S |
| `fj auth list` | `fj auth list` | one logged-in host per line (names only, no tokens). Stderr message if none | V |

## `fj repo` (group opts: `-H`, `-C`; positional `REPO`)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj repo create` | `repo create <NAME> [-d DESC] [-P] [-r REMOTE_NAME] [-p] [-S[=bool]]` | creates under **current user**; `NAME` is a bare name. Default branch `main`, no auto-init. `-r` creates a git remote (named REMOTE_NAME) in the cwd repo; `-p/--push` pushes current branch and sets upstream (implies remote `origin`); errors if that remote exists. Host from `-H` or cwd remote | S |
| `fj repo fork` | `repo fork <REPO> [--name N] [-R remote]` | forks into your account; `-H` conflicting with host inside `REPO` is an error. Does not clone | S |
| `fj repo migrate` | `repo migrate <CLONE_URL> <[OWNER/]NAME> [-m] [-p] [-i LIST] [-L URL] [-s SERVICE] [-t] [-l]` | `-i`: comma list of `lfs,wiki,issues,prs,milestones,labels,releases` or `all`; anything beyond `lfs` needs `-s` other than `git`. `-s`: git, github, gitlab, forgejo, gitea, gogs, onedev, gitbucket, codebase, pagure, bitbucket-dc. `-t` reads an access token from stdin, `-l` reads username then password from stdin (prefer `-t`). Target host from `-H`/cwd remote | S |
| `fj repo view` | `repo view [REPO] [-R remote]` | name, fork/mirror info, description, language, stars/watching/forks, issue/PR/release counts, URL | V |
| `fj repo readme` | `repo readme [REPO] [-R remote]` | prints README rendered as text | S |
| `fj repo clone` | `repo clone <REPO> [PATH] [-S[=bool]] [-I KEYFILE]` | libgit2 clone into `./<name>` (or PATH); adds `upstream` remote if the repo is a fork. HTTPS uses git credential helpers (fj token is **not** used) | S |
| `fj repo star` / `unstar` | `repo star [REPO] [-R remote]` | idempotent (prints "already starred") | S |
| `fj repo star-status` | `repo star-status [REPO] [-R remote] [--list]` | `--list` conflicts with REPO; lists all your starred repos | S |
| `fj repo watch` / `unwatch` | `repo watch [REPO] [-R remote]` | idempotent | S |
| `fj repo watch-status` | `repo watch-status [REPO] [-R remote] [--list]` | | S |
| `fj repo delete` | `repo delete <REPO>` | **irreversible**. Prompts `Are you sure you want to delete OWNER/NAME? (y/N)` on stdin; EOF/anything but yes/y -> cancelled, **exit 0** | S |
| `fj repo browse` | `repo browse [REPO] [-R remote]` | opens a browser (`open::that_detached`); useless for agents | S |
| `fj repo labels` | `repo labels [REPO] <view\|create\|delete\|edit>` (alias `label`) | REPO comes **before** the subcommand; no `-R` | V (view) |
| `fj repo labels view` | `repo labels [REPO] view [-a]` | label + numeric ID + description; `-a` shows archived | V |
| `fj repo labels create` | `repo labels [REPO] create <NAME> <HEXCOLOR> [-d[=DESC]] [-e] [-a]` | `-d` without value opens editor. `NAME` with `scope/name` + `-e` = exclusive scope | S |
| `fj repo labels delete` | `repo labels [REPO] delete <ID\|NAME>` | no confirm; name resolved to ID | S |
| `fj repo labels edit` | `repo labels [REPO] edit <ID\|NAME> [-n NAME] [-c HEX] [-d[=DESC]] [-e <bool>] [-a <bool>]` | | S |
| `fj repo edit` | `repo edit [REPO] [-a <bool>] [--default-branch B] [-d DESC] [--enable-prune <bool>] [--mirror-interval 8h30m0s] [--name N] [-p <bool>] [-t <bool>] [-w URL] [-A IMG] [-u]` | `-p` = private, `-t` = template, `-a` = archived. No flags = no API call. `-A` uploads avatar, `-u` removes it (conflict) | S |
| `fj repo units` | `repo units [REPO] <issues\|prs\|actions\|wiki\|packages\|projects\|releases>` (alias `unit`) | each unit edits repo settings via the repo-edit API; REPO before subcommand | S |
| `fj repo units issues` / `actions` / `packages` / `projects` / `releases` | `... <unit> [-e <bool>]` | enable/disable | S |
| `fj repo units prs` | `... prs [-e <bool>] [--allow-merge-commits <bool>] [--allow-rebase <bool>] [--allow-rebase-explicit <bool>] [--allow-rebase-update <bool>] [--allow-squash-merge <bool>] [--allow-fast-forward-only-merge <bool>] [--allow-manual-merge <bool>] [--autodetect-manual-merge <bool>] [--default-allow-maintainer-edit <bool>] [--default-delete-branch-after-merge <bool>] [--default-merge-style merge\|rebase\|rebase-merge\|squash\|fast-forward-only] [--default-update-style rebase\|merge] [--ignore-whitespace-conflicts <bool>]` | | S |
| `fj repo units wiki` | `... wiki [-e <bool>] [--branch B] [--external-url URL] [--globally-editable <bool>]` | `--external-url` sets an external wiki (per help, no URL = disable) | S |

## `fj issue` (`-R` global in group; repo from `-r` on create/search/templates, else from ID or git)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj issue create` | `issue create <TITLE> [--body T \| --body-file F\|-] [--template NAME \| --no-template] [--milestone M] [-r REPO] [--web]` | no body -> editor. Repo with templates requires `--template` or `--no-template`; repo disallowing blank issues requires `--template`. No flags for labels/assignees (only via template metadata). Success line goes to **stderr**: `created issue #N: TITLE` | S |
| `fj issue edit` | `issue edit <ID> <title\|body\|comment\|labels\|milestone>` | | S |
| `fj issue edit ... title` | `issue edit <ID> title [NEW_TITLE]` | omitted -> editor; empty/multiline title rejected | S |
| `fj issue edit ... body` | `issue edit <ID> body [NEW_BODY]` | omitted -> editor | S |
| `fj issue edit ... comment` | `issue edit <ID> comment <IDX> [NEW_BODY]` | `IDX` 0-based position in the comment list | S |
| `fj issue edit ... labels` | `issue edit <ID> labels [-a LABEL]... [-r LABEL]...` | repeat flags per label. Unknown labels print "'x' doesn't exist" and **exit 0**; org labels are also searched | S |
| `fj issue edit ... milestone` | `issue edit <ID> milestone <TITLE\|ID> \| --unset` | name lookup is a substring search, first hit wins | S |
| `fj issue comment` | `issue comment <ID> [BODY] [--body-file F\|-]` | no body -> editor | S |
| `fj issue assign` / `unassign` | `issue assign <ID> <USER>...` | merges with existing assignees (usernames lowercased) | S |
| `fj issue close` | `issue close <ID> [-w[=MSG]]` | `-w MSG` posts a comment first; bare `-w` opens editor. No reopen command exists | S |
| `fj issue search` | `issue search [QUERY] [-r REPO] [-l a,b] [-c USER] [-a USER] [-s open\|closed\|all] [-p N \| --all] [-m M1,M2]` | issues only (PRs excluded), page size 25, default state open. First line: `Page P out of T pages in total (N issues)`; entries `#N: TITLE (by USER)` | V |
| `fj issue view` | `issue view <ID> [body\|comment IDX\|comments\|assignees]` | default `body`; a PR number shows the PR view | V |
| `fj issue templates` | `issue templates [-r REPO]` | template file names (use with `--template`), contact links, whether `--no-template` is allowed (stderr) | V |
| `fj issue browse` | `issue browse <ID>` | opens browser | S |
| `fj issue depend` | `issue depend <add\|remove\|list>` | "A depends on B": B must be done first | S |
| `fj issue depend add` / `remove` | `issue depend add <ID> <TARGET_ID>...` | multiple targets; PRs allowed as targets; cross-repo via `owner/repo#N` | S |
| `fj issue depend list` | `issue depend list <ID>` | lines `N TITLE state` (open/closed/merged/draft) | S |
| `fj issue block` | `issue block <add\|remove\|list>` | "A blocks B" | S |
| `fj issue block add` / `remove` / `list` | `issue block add <ID> <TARGET_ID>...` | | S |

## `fj pr` (`-R` only **before** the subcommand; PR id optional = guessed from branch)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj pr search` | `pr search [QUERY] [-r REPO] [-l] [-c] [-a] [-s open\|closed\|all] [-p N \| --all] [-m]` | like issue search; first line `N pull requests` or page line; entries `#N: TITLE (by USER)` | V |
| `fj pr create` | `pr create [TITLE] [--base B] [--head H] [--body T \| --body-file F\|-] [-A] [-r REPO] [-w] [-a] [--milestone M]` | see [pull-requests](pull-requests.md). Head = current branch's upstream (needs `git push -u`). `--base ^[branch]` targets parent repo. Title `WIP: ...` = draft. No body and no `--autofill` -> editor. `-a/--agit` pushes `HEAD:refs/for/BASE` instead, then may prompt on stdin to change git config | S |
| `fj pr view` | `pr view [ID] [body\|comment IDX\|comments\|labels\|assignees\|diff [-p] [-e]\|files\|commits [-o]]` | header: `TITLE #N / By USER — STATE — +add -del / From HEAD into BASE`; states Draft/Open/Merged/Closed | V (body, comments, labels, assignees, files, commits) |
| `fj pr view ... diff` | `pr view [ID] diff [-p]` | unified diff (`-p` patch format) to stdout; `-e` opens editor (avoid) | S |
| `fj pr status` | `pr status [ID] [--wait]` | `Open — Can be merged` / `Merge conflicts`, `Draft`, `Closed`, or `Merged by USER on DATE`, then one line per CI context (`success\|pending\|warning\|failure\|skipped\|error CONTEXT`). `--wait`: polls with 5s x1.5 backoff until no context is pending (no timeout!). **Exit 0 even if CI failed** | V (merged PR) / S |
| `fj pr checkout` | `pr checkout <N\|^N> [--branch-name B] [-S[=bool]] [-I KEY]` | needs a git repo, **no uncommitted tracked changes** (untracked files OK), fetches `pull/N/head` via libgit2 (git credentials/ssh, not the fj token), creates/updates local branch `pr-HOST-OWNER-N`, force-checks it out; no upstream set. `^N` = PR of the parent repo. No `owner/repo#N` form | V (dirty error) / S |
| `fj pr comment` | `pr comment [ID] [BODY] [--body-file F\|-]` | | S |
| `fj pr assign` / `unassign` | `pr assign [-p ID] <USER>...` | PR via `-p/--pr` | S |
| `fj pr depend add/remove/list` | `pr depend add [-p ID] <TARGET>...` | | S |
| `fj pr block add/remove/list` | `pr block add [-p ID] <TARGET>...` | | S |
| `fj pr depend` / `fj pr block` | group commands | | S |
| `fj pr edit` | `pr edit [ID] <title\|body\|comment\|labels\|milestone>` | | S |
| `fj pr edit ... title` / `body` | `pr edit [ID] title [NEW]` | omitted -> editor | S |
| `fj pr edit ... comment` | `pr edit [ID] comment <IDX> [NEW_BODY]` | | S |
| `fj pr edit ... labels` | `pr edit [ID] labels [-a L]... [-r L]...` | same quirks as issue | S |
| `fj pr edit ... milestone` | `pr edit [ID] milestone <M> \| --unset` | | S |
| `fj pr close` | `pr close [ID] [-w[=MSG]]` | closes without merging; no reopen | S |
| `fj pr merge` | `pr merge [ID] [-M merge\|rebase\|rebase-merge\|squash\|manual\|fast-forward-only] [-d] [-t TITLE] [-m[=MSG]]` | **no confirmation, no CI/mergeability pre-check by fj** (server may refuse). Default method = repo default merge style else `merge`. `-d` deletes the head branch. Default message `Reviewed-on: URL`. `-t` not allowed with rebase/ff-only/manual | S |
| `fj pr browse` | `pr browse [ID]` | | S |
| `fj pr review` | `pr review [ID] [list\|request]` | default = `list` | V |
| `fj pr review list` | `pr review [ID] list [-c] [-a]` | `-c` inline comments, `-a` include stale/dismissed. Header `Approved\|Changes requested\|Comment\|Pending Review by USER`. Output `No reviews.` if none | V |
| `fj pr review request` | `pr review [ID] request [USER]... [-t TEAM]...` | **requests** reviewers; there is no command to submit an approval | S |

## `fj milestone` (`-R`, `-r` global in group)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj milestone search` | `milestone search [--state open\|closed\|all] [--title T]` | `--title` is a case-insensitive **substring** match (verified: `v0` matches every `v0.x.0`; confirmed in Forgejo's `milestone_list.go`). Everywhere fj resolves a milestone name, a numeric-looking name is taken as an ID. Lines `TITLE (state) N open, M closed`; no IDs shown | V |
| `fj milestone create` | `milestone create --state <open\|closed> [--description[=TEXT]] <TITLE>` | `--state` is **required**; `--description` bare opens editor; no due date support | S |
| `fj milestone view` | `milestone view <TITLE\|ID>` | first substring match | S |
| `fj milestone edit` | `milestone edit <TITLE\|ID> [--new-title T] [--description D] [--state open\|closed]` | first substring match | S |
| `fj milestone delete` | `milestone delete <TITLE\|ID>` | **no confirm**, first substring match -> can delete the wrong one | S |

## `fj wiki` (`-R`, `-r` global in group)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj wiki contents` | `wiki contents` | `- PageTitle` per line; wiki disabled -> `not found: The target couldn't be found.` | V |
| `fj wiki view` | `wiki view <PAGE>` | page title as listed; markdown shown as text with `> ` prefix | V |
| `fj wiki clone` | `wiki clone [-p PATH] [-S[=bool]] [-I KEY]` | clones `<repo>.wiki.git` into `./<name>-wiki` | S |
| `fj wiki browse` | `wiki browse <PAGE>` | | S |

## `fj actions` (`-R`, `-r` global in group)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj actions tasks` | `actions tasks [-p N]` | workflow **runs**, 20 per page: `#RUN (sha) STATUS NAME DURATION (event): title`; first line `N tasks`. Status text in minimal mode: success/failure/cancelled/waiting/running/skipped/blocked | V (0-task repo; 404 when Actions disabled) |
| `fj actions variables` | group | | S |
| `fj actions variables list` | `... list [-v]` | `NAME` or `NAME = value`; `-v` adds `(owner_id, repo_id)` | S |
| `fj actions variables create` | `... create <NAME> [DATA] [-f]` | no DATA -> editor; exists -> error unless `-f` (then updated) | S |
| `fj actions variables delete` | `... delete <NAME>` | no confirm | S |
| `fj actions secrets` | group | | S |
| `fj actions secrets list` | `... list` | `(created) NAME`; values never shown | S |
| `fj actions secrets create` | `... create <NAME> <DATA>` | **DATA is an argv value**, silently **overwrites** an existing secret (PUT) | S |
| `fj actions secrets delete` | `... delete <NAME>` | no confirm | S |
| `fj actions dispatch` | `actions dispatch <WORKFLOW_FILE> <REF> [-I key=value]...` | workflow file name e.g. `ci.yml`; `-I` repeatable; does not return run id | S |

## `fj release` (`-R`, `-r` global; releases are found by exact **release name**)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj release create` | `release create <NAME> (-t TAG \| -T[=TAG]) [-a FILE[:ASSET]]... [-b[=TEXT]] [-B BRANCH] [-d] [-p]` | exactly one of `--tag` (existing tag) / `--create-tag` (create via API at `-B` or default branch HEAD; default tag name = NAME). `-b` bare opens editor; no `--body-file` in v0.7.0. Attachments are uploaded after the release exists (partial failure leaves the release) | S |
| `fj release edit` | `release edit <NAME> [-n NEWNAME] [-t TAG] [-b[=TEXT]] [-d <bool>] [-p <bool>]` | | S |
| `fj release delete` | `release delete <NAME> [-t/--by-tag]` | **no confirm**; whether the git tag is also removed: U | S |
| `fj release list` | `release list [-p] [-d]` | **`-p`/`-d` are filters, not "include" toggles**: no flag = only normal releases; `-p` = only pre-releases; `-d` = only drafts (drafts need write access); `-p -d` = both properties at once. Single request, server page size ~30 (30 lines seen), no paging, so an empty or short list never proves absence. Lines `NAME` + `(prerelease)`/`(draft)` | V (flag semantics on codeberg.org/forgejo/forgejo) |
| `fj release view` | `release view <NAME> [-t/--by-tag]` | author, date, body, asset names (+ `source.zip`, `source.tar.gz`) | S |
| `fj release browse` | `release browse [NAME]` | | S |
| `fj release asset` | group | | S |
| `fj release asset create` | `release asset create <RELEASE> <FILE> [ASSET_NAME]` | | S |
| `fj release asset delete` | `release asset delete <RELEASE> <ASSET>` | no confirm | S |
| `fj release asset download` | `release asset download <RELEASE> <ASSET> [-o FILE]` | refuses to overwrite an existing file; `source.zip`/`source.tar.gz` supported | S |

## `fj tag` (`-R`, `-r` global in group)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj tag create` | `tag create <NAME> [-b[=MSG]] [-B BRANCH]` | server-side tag via API (target = `-B` else default branch HEAD) | S |
| `fj tag delete` | `tag delete <NAME>` | no confirm; deletes the tag on the server | S |
| `fj tag list` | `tag list [-p N]` | names only, 20 per page | V |
| `fj tag view` | `tag view <NAME>` | name, object id, message | S |

## `fj user` (`-R` only **before** subcommand; needs a host via `-H` or git remote)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj user search` | `user search <QUERY> [-p N]` | | H |
| `fj user view` | `user view [USER]` | omit = yourself | H |
| `fj user browse` | `user browse [USER]` | | S |
| `fj user follow` / `unfollow` | `user follow <USER>` | | H |
| `fj user following` / `followers` | `user following [USER]` | | H |
| `fj user block` / `unblock` | `user block <USER>` | | H |
| `fj user repos` | `user repos [USER] [--starred] [--sort name\|modified\|created\|stars\|forks] [--page N]` | 50 per page, sorted only within a page; lines `- owner/name`, footer `Showing a-b of n results (p/t)` | V |
| `fj user orgs` | `user orgs [USER]` | | S |
| `fj user activity` | `user activity [USER]` | | S |
| `fj user edit` | `user edit <bio\|name\|pronouns\|location\|activity\|email\|website>` | | S |
| `fj user edit bio` | `user edit bio [CONTENT]` | omitted -> editor | S |
| `fj user edit name` / `pronouns` / `location` / `website` | `user edit name [VALUE] [-u]` | `-u` clears | S |
| `fj user edit activity` | `user edit activity -v <hidden\|public>` | | S |
| `fj user edit email` | `user edit email [-v hidden\|public] [-a ADDR]... [-r ADDR]...` | **v0.7.0 bug**: `-v` writes `hide_activity`, not email visibility. Do not use `-v` here | S |
| `fj user key` | `user key <list\|view\|delete\|upload>` | | S |
| `fj user key list` | `user key list [-v]` | | H |
| `fj user key view` / `delete` | `user key view <ID>` | delete: no confirm | H / S |
| `fj user key upload` | `user key upload [FILE\|-] [-t TITLE] [-f] [-r]` | FILE = public key (must end in `.pub` unless `-f`/stdin; must be one line `ssh-...`); omitted FILE or TITLE triggers prompts. `-r` read-only key | S |
| `fj user gpg` | `user gpg <list\|view\|delete\|upload\|verify>` | needs `gpg` binary | S |
| `fj user gpg list` / `view` | `user gpg list [-v]` | | H |
| `fj user gpg delete` | `user gpg delete <ID> [-f]` | prompts unless `-f`; unverifies all commits signed with it | S |
| `fj user gpg upload` | `user gpg upload <KEY_ID_OR_EMAIL> [-n]` | `gpg --export --armor` then signs a server token with gpg (pinentry may prompt); `-n` skips verification | S |
| `fj user gpg verify` | `user gpg verify <ID>` | | S |

## `fj org` (`-R` only **before** subcommand)

| Command | Syntax | Notes | St |
|---|---|---|---|
| `fj org list` | `org list [-p N \| -o]` | `-o` = only orgs you belong to (no paging); lines `- name` | V (-o) |
| `fj org view` | `org view <NAME>` | | S |
| `fj org create` | `org create <NAME> [-f FULL] [-d DESC] [-e MAIL] [-l LOC] [-w URL] [-v private\|limited\|public] [-a <bool>]` | name validation done client-side | S |
| `fj org edit` | `org edit <NAME> [same options]` | cannot rename | S |
| `fj org activity` | `org activity <NAME>` | (help text says "Edit..." - a typo upstream; it lists activity) | S |
| `fj org members` | `org members <ORG> [-p N]` | falls back to public members if you are not a member | S |
| `fj org visibility` | `org visibility <ORG> [-s private\|public]` | **changes only YOUR OWN membership visibility in the org, not the org's visibility** (org visibility: `fj org edit ORG -v public\|limited\|private`). **v0.7.0 bug**: `--set public` calls the "conceal" API like `--set private`; verify by running without `-s` | S |
| `fj org team` | `org team <list\|view\|create\|edit\|delete\|repo\|member>` | | H |
| `fj org team list` | `org team list <ORG>` | | H |
| `fj org team view` | `org team view <ORG> <NAME> [-p]` | `-p` lists permissions | H |
| `fj org team create` | `org team create <ORG> <NAME> [-c] [-i] [-A] [-d DESC] [-r p1,p2\|all] [-w p1,p2\|all]` | permissions: wiki, ext_wiki, issues, ext_issues, pulls, projects, actions, code, releases, packages | H |
| `fj org team edit` | `org team edit <ORG> <NAME> [-n NEW] [-c <bool>] [-i <bool>] [-A <bool>] [-d] [-r] [-w]` | | H |
| `fj org team delete` | `org team delete <ORG> <NAME>` | prompts (y/N), EOF = cancelled, exit 0; repos are not deleted | S |
| `fj org team repo` | `org team repo <list\|add\|rm>` | | H |
| `fj org team repo list` | `... list <ORG> <TEAM> [-p N]` | | H |
| `fj org team repo add` / `rm` | `... add <ORG> <TEAM> <REPO_NAME>` | rm does not delete the repo | H |
| `fj org team member` | `org team member <list\|add\|rm>` | | H |
| `fj org team member list` | `... list <ORG> <TEAM> [-p N]` | | H |
| `fj org team member add` / `rm` | `... add <ORG> <TEAM> <USER>` | no confirm | H |
| `fj org label` | `org label <list\|add\|edit\|rm>` | (wiki says `delete`; the real name is `rm`) | H |
| `fj org label list` | `org label list <ORG>` | | H |
| `fj org label add` | `org label add <ORG> <NAME> <HEX> [-d DESC] [-e]` | | H |
| `fj org label edit` | `org label edit <ORG> <NAME> [-n NEW] [-c HEX] [-d DESC] [-e] [-a <bool>]` | `-e` is a switch here (cannot unset) | H |
| `fj org label rm` | `org label rm <ORG> <LABEL>` | no confirm | S |
| `fj org repo` | `org repo <list\|create>` | | H |
| `fj org repo list` | `org repo list <ORG> [-p N]` | | S |
| `fj org repo create` | `org repo create <ORG> <REPO> [-d] [-P] [-r REMOTE_NAME] [-p] [-S[=bool]]` | same semantics as `repo create` | S |

## Differences between the wiki (v0.5.0 text) and v0.7.0

- Wiki: PR `--body-from-file`, labels `--remove`, `org label delete`. Real: `--body-file`, `--rm`/`-r`, `rm`.
- Wiki: org names without `.`; help/source allow `-_.`.
- Not yet released (main branch after v0.7.0, absent from the installed binary): `fj pr wip`, `fj pr unwip`, `fj release create --body-file/-F`.

## Appendix: exact paths for rows that share a table line

Each line gives the literal command path and its concrete syntax (same semantics as the shared row above).

| Path | Syntax |
|---|---|
| `fj repo unstar` | `fj repo unstar [REPO] [-R remote]` |
| `fj repo unwatch` | `fj repo unwatch [REPO] [-R remote]` |
| `fj repo units actions` | `fj repo units [REPO] actions -e <true\|false>` |
| `fj repo units packages` | `fj repo units [REPO] packages -e <true\|false>` |
| `fj repo units projects` | `fj repo units [REPO] projects -e <true\|false>` |
| `fj repo units releases` | `fj repo units [REPO] releases -e <true\|false>` |
| `fj issue edit title` | `fj issue edit <ID> title "New title"` |
| `fj issue edit body` | `fj issue edit <ID> body "New body"` |
| `fj issue edit comment` | `fj issue edit <ID> comment <IDX> "New text"` |
| `fj issue edit labels` | `fj issue edit <ID> labels --add L1 --add L2 --rm L3` |
| `fj issue edit milestone` | `fj issue edit <ID> milestone "Title"` / `fj issue edit <ID> milestone --unset` |
| `fj issue unassign` | `fj issue unassign <ID> USER...` |
| `fj issue view body` | `fj issue view <ID> body` (default) |
| `fj issue view comment` | `fj issue view <ID> comment <IDX>` |
| `fj issue view comments` | `fj issue view <ID> comments` |
| `fj issue view assignees` | `fj issue view <ID> assignees` |
| `fj issue depend remove` | `fj issue depend remove <ID> TARGET...` |
| `fj issue block remove` | `fj issue block remove <ID> TARGET...` |
| `fj issue block list` | `fj issue block list <ID>` |
| `fj pr view body` | `fj pr view [ID] body` (default) |
| `fj pr view comment` | `fj pr view [ID] comment <IDX>` (0-based) |
| `fj pr view comments` | `fj pr view [ID] comments` |
| `fj pr view labels` | `fj pr view [ID] labels` |
| `fj pr view assignees` | `fj pr view [ID] assignees` |
| `fj pr view diff` | `fj pr view [ID] diff [-p]` |
| `fj pr view files` | `fj pr view [ID] files` |
| `fj pr view commits` | `fj pr view [ID] commits [-o]` |
| `fj pr unassign` | `fj pr unassign -p ID USER...` |
| `fj pr depend add` | `fj pr depend add -p ID TARGET...` |
| `fj pr depend remove` | `fj pr depend remove -p ID TARGET...` |
| `fj pr depend list` | `fj pr depend list -p ID` |
| `fj pr block add` | `fj pr block add -p ID TARGET...` |
| `fj pr block remove` | `fj pr block remove -p ID TARGET...` |
| `fj pr block list` | `fj pr block list -p ID` |
| `fj pr edit title` | `fj pr edit ID title "New title"` |
| `fj pr edit body` | `fj pr edit ID body "New body"` |
| `fj pr edit comment` | `fj pr edit ID comment <IDX> "New text"` |
| `fj pr edit labels` | `fj pr edit ID labels --add L --rm L` |
| `fj pr edit milestone` | `fj pr edit ID milestone "Title"` / `--unset` |
| `fj user unfollow` | `fj user unfollow <USER>` |
| `fj user followers` | `fj user followers [USER]` |
| `fj user unblock` | `fj user unblock <USER>` |
| `fj user edit pronouns` | `fj user edit pronouns "they/them"` / `-u` |
| `fj user edit location` | `fj user edit location "City"` / `-u` |
| `fj user edit website` | `fj user edit website URL` / `-u` |
| `fj user key delete` | `fj user key delete <ID>` (ID from `user key list`) |
| `fj user gpg view` | `fj user gpg view <ID>` |
| `fj org team repo rm` | `fj org team repo rm <ORG> <TEAM> <REPO_NAME>` |
| `fj org team member rm` | `fj org team member rm <ORG> <TEAM> <USER>` |

# Output, parsing, pagination, exit codes

## Facts (VERIFIED unless marked)

- **No JSON, no `--format`, no `--json`, no raw API command.** `--style` is the only output option. Upstream has an open request "Raw API access" (issue #794 on codeberg.org/forgejo-contrib/forgejo-cli, seen via `fj issue search`). Treat every output as human text whose layout can change between versions.
- `--style fancy|minimal` (global, before the subcommand). **When stdout is not a terminal, output is always minimal** (no ANSI colors, `-` instead of bullets/dashes, markdown bodies printed as `> line`). Agents are always in this mode; `--style fancy` is a no-op in a pipe.
- Language: in a non-TTY the messages are always English (en-US). Parsing is therefore locale-independent for agents; on a TTY `LC_MESSAGES`/`LANG` select translations (including y/N words).
- Some success/status lines go to **stderr** (e.g. `created issue #N: TITLE`, `issue templates` hints, the "no hosts" note of `auth list`). Use `2>&1` when you need them; keep stdout/stderr separate when parsing lists.
- Errors: `Error: <message>` + optional `Caused by:` + `Location: src/file.rs:line` on stderr, exit **1**. Usage errors (clap): `error: ...` exit **2**. Prompt cancellations and many soft failures: exit **0**.
- Non-ASCII characters (`—`, `…`) can still appear in minimal mode (e.g. PR header `By USER — Merged — +176 -5`). Do not assume pure ASCII.
- Long lines: bodies are not re-wrapped in minimal mode; in fancy mode text wraps at ≤80 columns.

## Parse-friendly lines (relied on only if you must; re-check on version change)

| Command | Line shape |
|---|---|
| `issue search`/`pr search` | header (`Page P out of T pages in total (N issues)` / `N pull requests`), then `#NUM: TITLE (by USER)` -> regex `^#(\d+): (.*) \(by (.+)\)$` |
| `pr status` | `Open — Can be merged` / `... Merge conflicts` / `Merged by ...`; context lines `- STATE CONTEXT` (bullet `-`) |
| `pr view` header | line 1 `TITLE #N`; line 2 `By USER — STATE — +A -D`; line 3 `From `HEAD` into `BASE`` |
| `actions tasks` | `#RUN (sha) STATUS NAME DURATION (event): TITLE` |
| `release list` | `NAME [state]` ; `tag list`: `NAME` ; `milestone search`: `TITLE (state) N open, M closed` |
| `user repos` / `org list` / `wiki contents` | `- item` per line |
| creation commands | `created issue #N: T` (stderr), `created pull request #N: T`, `Created release NAME`, `created new repo at URL` |

Prefer *verifying through a second read command* over parsing a success message; for an object number, parse the creation message once, then `view` it.

## Getting structured data anyway

1. Re-read with several narrow commands (`pr view ID files`, `pr view ID commits --oneline`, `pr status ID`) and extract fields by regex/`awk`.
2. For data fj cannot produce (CI logs, formal reviews, assignee lists of many issues, JSON), see "What fj cannot do" in [safety](safety.md). A direct API call (`GET https://HOST/api/v1/...` with the user's token) is a last resort that needs the user's agreement and a token supplied through an environment variable that the user exports - never extracted from fj's key file.
3. For user-facing summaries, do not dump whole bodies: use `| head -n 40`.

## Pagination and limits

| Command | Page size | How to page |
|---|---|---|
| `issue search`, `pr search` | 25 | `-p N` or `--all` (auto loops; header then says "Page 1 out of 1") |
| `actions tasks` | 20 | `-p N` |
| `tag list` | 20 | `-p N`; empty output = past the end |
| `user repos` | 50 | `--page N` (sort applies within the page) |
| `org list`, `org members`, `org repo list`, `org team repo list`, `org team member list` | 20 | `-p N`, footer shows page/total |
| `user search` | server default | `-p N` |
| `release list` | single request, ~30 entries (verified 30) | no paging; filters `-p` (only prereleases), `-d` (only drafts) |
| `issue view N comments`, `pr view files/commits`, `milestone search`, `repo labels view`, `actions variables/secrets list`, `pr review list` | all pages are fetched (or one request returns all) | - |

API rate limits are not handled specially by fj (no retry/backoff; a 429 would surface as `unexpected status code 429 ...` [INFERENCE]). On large repos: avoid `--all` in loops, restrict with `--state`, `-l`, `-m`, `-c`, and a query; process page by page.

## Waiting / polling

`pr status --wait` is the only built-in wait (poll interval 5 s x1.5, unbounded). Always wrap with `timeout`. For everything else (workflow dispatched, release published) poll a read command with your own bounded loop and a sleep of ≥10 s.

## Stdin / editor behaviour (non-interactive hygiene)

- Commands that may open `$EDITOR` when a value is missing: issue create/edit/comment/close -w, pr create/edit/comment/close -w/merge -m, milestone create --description, repo labels -d, release -b, tag -b, actions variables create, user edit bio, user key/gpg flows. In agent shells `EDITOR` may be `true` (no-op: empty content is silently submitted) or unset (`unable to locate editor`). Always provide values.
- Prompts read stdin (`repo delete`, `org team delete`, `user gpg delete`, `user key upload` guesses, `pr create --agit` config question, `auth add-token`, `repo migrate -t/-l`). Run with `< /dev/null` unless you deliberately feed an answer. EOF = "no".
- `--body-file -` / `FILE -` read stdin for: issue create/comment, pr create/comment, user key upload.

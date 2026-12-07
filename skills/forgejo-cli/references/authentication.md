# Authentication and credentials

## What exists

| Command | Purpose | Who runs it |
|---|---|---|
| `fj -H HOST auth login` | OAuth2 in the browser (PKCE, callback on `127.0.0.1:26218`). Works only for hosts with a known client id: built-ins (codeberg.org, code.forgejo.org, *.next.forgejo.org, git.disroot.org, git.pub.solar, git.gay, git.lix.systems, code.ffmpeg.org, forge.fedoraproject.org, codefloe.com, ...) or entries `HOST CLIENT_ID` in `~/.config/forgejo-cli/client_ids` / `/etc/fj/client_ids`. Tokens auto-refresh | **the user** (needs a browser) |
| `fj -H HOST auth add-token [TOKEN]` | store an application token (create it at `https://HOST/user/settings/applications`) | **the user**, or a pipe from a secret store |
| `fj auth list` | hosts you are logged in to (names only) | agent OK |
| `fj auth logout HOST` | forget a host locally (positional, exactly as in `auth list`) | only on request |
| `fj -H HOST auth use-ssh [true\|false]` | make SSH the default transport for clone/checkout/create/wiki clone on that host | on request |
| `fj [-H HOST] whoami` | `currently signed into USER@HOST` -> proves the token works | agent OK |

## Storage (SOURCE-VERIFIED; macOS path VERIFIED by `ls`)

- File: `keys.json`, mode `0600`, plaintext JSON with tokens (and OAuth refresh tokens).
  - macOS: `~/Library/Application Support/forgejo-cli.forgejo-cli/keys.json`
  - Linux: `$XDG_DATA_HOME/forgejo-cli/keys.json` (usually `~/.local/share/forgejo-cli/keys.json`) [INFERENCE from the `directories` crate]
  - Windows: under `%APPDATA%\forgejo-cli\...` [INFERENCE]
  - legacy fallback: a `Cyborus` project dir; migrated automatically with a notice.
- It also stores `aliases` (ssh host -> http host, learned at login) and `default_ssh` (hosts for `use-ssh`).
- **Never `cat`, `grep`, upload, or print this file.** `fj auth list` and `fj whoami` give everything an agent needs.
- Several instances at once are supported: one entry per host (`host[/path]` key). The instance for a command comes from `-H`/remote/repo-arg (see [repo-targeting](repo-targeting.md)); there is no "current account" to switch. Anonymous requests are used when the host has no entry.

## Diagnosing auth problems

| Symptom | Meaning | Action |
|---|---|---|
| `unauthorized: token is required` | host has no stored login (or wrong host chosen) | `fj auth list`; confirm host spelling/`-H`; ask the user to log in |
| `unauthorized` / 401 with login present | token revoked or expired (application tokens do not expire unless set so) | user re-runs `auth logout HOST` then `auth login/add-token` |
| 403-type error on a write (exact fj message not observed) | token lacks scope, or user lacks repo permission | check the token scopes in the web UI; check your role in the repo |
| `not found` on a repo you know exists | private repo and the request was anonymous or token user has no access | `fj whoami -H HOST`; verify owner/repo spelling |
| `Can't refresh token: no client info` | OAuth login for a host removed from the client-id list | re-login with a token |
| `auth add-token`: "already exists" | host already has a login; fj never overwrites | user runs `auth logout HOST` first |
| clone/checkout: `server requires authentication that we do not support` | HTTPS **git** transport does not use the fj token | configure a git credential helper, or use `-S`/`auth use-ssh` |
| `invalid or unknown remote ssh hostkey` | host not in `known_hosts` | `ssh-keyscan -H HOST >> ~/.ssh/known_hosts` (append!) or one manual `git ls-remote` |

## SSH vs HTTPS

- `fj` API calls always use HTTPS with the token.
- Git transport (`repo clone`, `pr checkout`, `wiki clone`, `repo create --push`, `pr create --agit`) is done by libgit2: HTTPS uses git's credential configuration, SSH uses ssh-agent / `~/.ssh/config` identity files, or `-I KEYFILE`.
- Per call: `-S` (= `--ssh=true`) / `--ssh=false`. Default per host: `fj -H HOST auth use-ssh true|false`.

## Handling tokens safely

1. Do **not** ask the user to paste a token into chat. Tell them to run, in their own terminal: `fj -H HOST auth login` (preferred) or `fj -H HOST auth add-token` (the prompt echoes input on a TTY).
2. If a token must be provided non-interactively, it must come from a secret store the user controls, piped on stdin: `pass show forgejo/HOST | fj -H HOST auth add-token`. Do not put the token in argv (`auth add-token TOKEN` appears in shell history and `ps`).
3. Never include tokens, `Authorization` headers, or URLs with embedded credentials (`https://user:token@host/...`) in outputs; `scripts/fj-preflight.sh` masks credentials in remote URLs.
4. A token in a git remote URL is a smell: tell the user, do not copy it.
5. `fj repo migrate --token` / `--login` read the *source* host credentials from stdin (one line for the token; two lines user/password for `--login`). Feed them from a secret store, never from argv.
6. Application tokens should have the minimum scopes for the task (read-only tokens are enough for all `view/list/search` commands).

## Actions secrets and variables

Covered in [actions](actions.md): `actions secrets create NAME DATA` takes the secret as an **argument** (no stdin mode), so the value is visible in the process list during execution and in shell history unless it comes from an environment variable expansion. Prefer the web UI or let the user run the command.

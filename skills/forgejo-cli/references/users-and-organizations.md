# Users, keys, organizations, teams

Commands in `user` and `org` need a host: `-H HOST` (or a git remote). `-R` must precede the subcommand (`fj user -R origin repos`). There is no repo argument.

## Users (read)

```bash
fj -H HOST user search QUERY [-p N]
fj -H HOST user view [USER]              # omit USER = yourself
fj -H HOST user repos [USER] [--starred] [--sort name|modified|created|stars|forks] [--page N]   # 50/page; footer "Showing a-b of n results (p/t)"  [V]
fj -H HOST user orgs [USER]
fj -H HOST user followers [USER]  ;  fj -H HOST user following [USER]
fj -H HOST user activity [USER]
```
`user browse` opens a browser; skip. Follow/unfollow/block/unblock are social writes (`user follow USER`, ...): only on explicit request; `block` affects what that person can do to the user's repos.

## Edit own profile (write, on request)

```bash
fj -H HOST user edit bio "text"            # no text -> editor
fj -H HOST user edit name "Full Name"      # -u clears; same for pronouns, location, website URL
fj -H HOST user edit activity -v hidden    # hidden|public
fj -H HOST user edit email -a new@example.com   # add;  -r old@example.com remove
```
**Do not use `user edit email --visibility/-v`**: in v0.7.0 it sets the *activity* visibility instead of the e-mail visibility (source bug). Verify profile changes with `user view`.

## SSH keys (write)

```bash
fj -H HOST user key list [-v]
fj -H HOST user key view ID
fj -H HOST user key upload ~/.ssh/id_ed25519.pub -t "laptop 2026" [-r]    # -r read-only key
cat key.pub | fj -H HOST user key upload - -t "ci-runner"
fj -H HOST user key delete ID                 # no confirm; ask the user, show `key view ID` first
```
Always pass the file **and** `-t` (otherwise it searches `~/.ssh/id_*.pub` and prompts y/N). Only public keys: the command refuses anything that is not one line starting `ssh-` (and files not named `*.pub`) unless `-f` - **never use `-f`**; never read or upload private keys. Verify with `key list`.

## GPG keys (write; needs `gpg`)

```bash
fj -H HOST user gpg list [-v] ; fj -H HOST user gpg view ID
fj -H HOST user gpg upload KEYID_OR_EMAIL        # exports public key, signs a server token with gpg (pinentry may prompt the user)
fj -H HOST user gpg upload KEYID --no-verify     # only keys whose e-mail is on the account
fj -H HOST user gpg verify ID
fj -H HOST user gpg delete ID                    # prompts y/N; -f skips the prompt. Unverifies every commit signed with this key
```
Signing requires the user's passphrase/pinentry: let the user run `upload`/`verify`. For `delete`, never add `-f` yourself.

## Organizations

```bash
fj -H HOST org list [-p N | -o]            # -o = only mine
fj -H HOST org view ORG                    # visibility, member/team counts, website/mail/location, description
fj -H HOST org members ORG [-p N]          # public members only if you are not a member
fj -H HOST org activity ORG
fj -H HOST org repo list ORG [-p N]
fj -H HOST org repo create ORG NAME -d "desc" [-P]
```
Create/edit (write, on request): `fj -H HOST org create NAME -f "Display Name" -d "..." -v public|limited|private [-e mail -l loc -w url -a true|false]`, `fj -H HOST org edit NAME ...` (no rename). Names: alphanumerics plus `- _ .`, start/end alphanumeric, no consecutive separators. There is **no org delete** command.
**Making an org public/limited/private is `fj -H HOST org edit ORG -v public|limited|private`.** `org visibility` is something else: it shows/changes only *your own membership* visibility in that org. Own membership visibility: `fj -H HOST org visibility ORG` (show), `... -s private|public` (change). **v0.7.0 bug**: `-s public` calls the conceal API (same as private) - always re-run `org visibility ORG` to see the real state and tell the user to use the web UI if it is wrong.

## Org labels

```bash
fj -H HOST org label list ORG
fj -H HOST org label add ORG "scope/name" ff8800 -d "desc" [-e]
fj -H HOST org label edit ORG NAME [-n NEW] [-c HEX] [-d DESC] [-e] [-a true|false]
fj -H HOST org label rm ORG NAME       # no confirm; removes from all repos of the org
```
(The wiki says `delete`; the binary says `rm`.)

## Teams and permissions (write; access control)

```bash
fj -H HOST org team list ORG
fj -H HOST org team view ORG TEAM [-p]                     # -p lists permissions
fj -H HOST org team create ORG TEAM -d "desc" -r issues,pulls,code -w issues,pulls [-c] [-i] [-A]
fj -H HOST org team edit ORG TEAM [-n NEW] -w code,releases [-c true|false] [-i true|false] [-A true|false]
fj -H HOST org team member list ORG TEAM
fj -H HOST org team member add ORG TEAM USER
fj -H HOST org team member rm ORG TEAM USER
fj -H HOST org team repo list ORG TEAM
fj -H HOST org team repo add ORG TEAM REPO_NAME            # REPO_NAME without owner
fj -H HOST org team repo rm ORG TEAM REPO_NAME
fj -H HOST org team delete ORG TEAM                        # prompts y/N; repos stay
```
Permissions for `-r` (read) and `-w` (read+write): `wiki ext_wiki issues ext_issues pulls projects actions code releases packages` or `all`. `-c` can create repos, `-i` all repos, `-A` org admin.
Safety: team/member changes are privilege changes. Never grant `-A`, `-i`, `-w all` or add members unless the user named the person, team and level. Show `team view ORG TEAM -p` and `team member list` before and after. Team names: alphanumeric only. Removing the last owner-level access can lock people out.

# Releases and tags

Group options `-R`/`-r` work in any position. Releases are looked up by exact **release name** (first match), tags by tag name. Use `-r OWNER/REPO` with `-H HOST`.

## Tags (server-side API; git tags are a separate, local-first mechanism)

```bash
fj -H HOST tag list -r OWNER/REPO [-p N]               # names only, 20/page. [V]
fj -H HOST tag view -r OWNER/REPO v1.2.0               # name, object id, message
fj -H HOST tag create -r OWNER/REPO v1.2.0 --body "Release 1.2.0" --branch main   # write
fj -H HOST tag delete -r OWNER/REPO v1.2.0             # write, destructive, no confirm
```
- `tag create` creates the tag through the API at the head of `--branch` (default: the default branch). To tag a specific local commit use git: `git tag -a v1.2.0 <sha> -m "..." && git push origin v1.2.0`.
- Put the name **before** optional-value flags: `tag create v1.2.0 -b "msg"`; `tag create -b v1.2.0` would treat `v1.2.0` as the message (clap behavior; not run).
- Deleting a tag that has a release leaves/breaks the release; check `release list` first. Ask the user and name the tag explicitly before `tag delete`.
- Verify: `tag view NAME` / `tag list`; locally `git fetch --tags --prune`.

## Releases

```bash
fj -H HOST release list -r OWNER/REPO                  # only normal releases, one page (~30). [V]
fj -H HOST release list -r OWNER/REPO -p               # ONLY pre-releases (filter, not "include"). [V]
fj -H HOST release list -r OWNER/REPO -d               # ONLY drafts (needs write access to see any)
fj -H HOST release view -r OWNER/REPO "v1.2.0"         # by release NAME; --by-tag/-t treats the argument as a tag name
```
To see everything run all three (`list`, `-p`, `-d`) and merge; an empty result does not mean there are no releases. Lines are `NAME` plus `(prerelease)`/`(draft)`. `view`/`edit`/`delete`/asset commands locate releases by name through all pages, so they are not limited by this. `view` prints author, date, body (each line prefixed `> `), and assets (always also `source.zip`, `source.tar.gz`).

### Create (write)

Pre: user approved version, notes, target; tag state known (`tag list`, `git tag -l`); files to attach exist.

```bash
# new tag created on the server at the branch head + release
fj -H HOST release create -r OWNER/REPO "v1.2.0" --create-tag=v1.2.0 --branch main --body "Notes" --attach dist/app.tar.gz --attach dist/app.sig:app-linux.sig
# release for a tag that already exists (e.g. pushed with git)
fj -H HOST release create -r OWNER/REPO "v1.2.0" --tag v1.2.0 --body "$(cat RELEASE_NOTES.md)" --prerelease --draft
```
- Exactly one of `--tag` / `--create-tag` (both -> error; none -> `must select tag with --tag or --create-tag`). `--create-tag` without a value uses the release name as tag name; always write `--create-tag=NAME`.
- `--body` bare (no value) opens the editor; v0.7.0 has **no** `--body-file` (only on main). Use `--body "$(cat file)"`.
- `--attach FILE[:ASSET_NAME]`, repeatable; uploaded **after** the release is created. If an upload fails, the release exists without it: fix with `release asset create`, don't re-create.
- `-d` creates a draft (invisible to the public), `-p` marks prerelease.
- `--create-tag --branch B` tags the **remote** head of B, not your local checkout. Before creating, compare `git ls-remote REMOTE refs/heads/B` with the commit you intend to release (and push first if needed); run from any branch.
- Verify: `release view "v1.2.0"` (assets listed), `tag view v1.2.0`.

### Edit (write)

```bash
fj -H HOST release edit -r OWNER/REPO "v1.2.0" --rename "v1.2.0 final" --body "New notes" --draft false --prerelease false
```
`--draft`/`--prerelease` take explicit `true|false`. Publishing a draft = `--draft false`. Replacing the body discards the old one: `release view` first and keep a copy.

### Assets

```bash
fj -H HOST release asset create -r OWNER/REPO "v1.2.0" dist/app.zip [ASSET_NAME]
fj -H HOST release asset download -r OWNER/REPO "v1.2.0" app.zip -o ./app.zip     # refuses to overwrite; also source.zip / source.tar.gz
fj -H HOST release asset delete -r OWNER/REPO "v1.2.0" app.zip                      # no confirm
```
Asset names are exact; `-o` must be a **file path** (a directory fails); the `release asset` commands find the release by exact release *name* only (no `--by-tag`; if the name differs from the tag, read it from `release list`). Files are read fully into memory before upload (large files: prefer the web UI).

### Delete (destructive)

`fj -H HOST release delete -r OWNER/REPO "v1.2.0"` (by release name) or `fj -H HOST release delete -r OWNER/REPO v1.2.0 --by-tag` (argument is a tag name; `--by-tag` is a switch). No confirmation. Whether the underlying git tag is also removed is **UNVERIFIED**; after deleting, run `tag list` and tell the user what remains. Require explicit confirmation naming the release.

## Releases + git tags workflow

1. Ensure the release commit is on the remote branch: `git push origin main` (git).
2. Either `git tag -a v1.2.0 -m "..." && git push origin v1.2.0` (git) then `fj release create ... --tag v1.2.0`, or let fj create the tag with `--create-tag=v1.2.0 --branch main` (tag lands on the remote branch head, which must equal the commit you intend).
3. Verify with `fj release view` and `git ls-remote --tags origin v1.2.0`; `git fetch --tags`.

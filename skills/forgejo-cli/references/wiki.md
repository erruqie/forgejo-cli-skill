# Wiki

`fj` can read the wiki and clone it; it cannot create/edit pages (do that through git). Group options `-R`/`-r` work in any position.

```bash
fj -H HOST wiki contents -r OWNER/REPO                 # "- Title" per page   [V on codeberg.org/forgejo-contrib/forgejo-cli]
fj -H HOST wiki view -r OWNER/REPO "Page Title"        # title, blank line, content (lines prefixed "> ")   [V]
fj -H HOST wiki clone -r OWNER/REPO -p ./repo-wiki     # clones REPO.wiki.git (default ./REPO-wiki); [-S] ssh, [-I key]
fj -H HOST wiki browse -r OWNER/REPO "Page Title"      # opens a browser: not for agents; give the user the URL instead
```
- Page names are the titles as printed by `contents` (quote names with spaces). Content must be UTF-8.
- Errors: `not found: The target couldn't be found.` = wiki disabled (enable: `fj repo units REPO wiki -e true`) or page/repo missing **[V]**.
- Wiki content shown by `view` is prefixed with `> ` per line in minimal mode (fancy mode renders Markdown). Strip `^> ` when you need the raw text, or clone the wiki and read files.
- Editing: `fj wiki clone`, edit Markdown files, `git add/commit/push` inside the clone (git, not fj). Wiki branch name is configurable (`repo units REPO wiki --branch B`).
- Cloning over HTTPS needs git credentials for private repos (same caveat as `repo clone`).

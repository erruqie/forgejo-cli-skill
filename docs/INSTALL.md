# Installing the `forgejo-cli` skill

Fastest: `npx skills add erruqie/forgejo-cli-skill`. Manual options below.

The skill is a plain Agent Skills directory (https://agentskills.io/specification): `SKILL.md` + `references/` + `scripts/`. The directory name must stay `forgejo-cli` (it must equal `name` in the frontmatter). It requires the `fj` binary (forgejo-cli) and `git`; install `fj` with your package manager (`brew install forgejo-cli`, `cargo install forgejo-cli`, or a release binary from https://codeberg.org/forgejo-contrib/forgejo-cli/releases), then log in yourself: `fj -H YOUR_HOST auth login`.

Copy or symlink the whole directory (one copy is enough; tools that read several locations will find it once):

| Agent | User-wide (all projects) | Project-only |
|---|---|---|
| Claude Code | `~/.claude/skills/forgejo-cli/` | `<repo>/.claude/skills/forgejo-cli/` |
| Codex | `~/.agents/skills/forgejo-cli/` | `<repo>/.agents/skills/forgejo-cli/` |
| OpenCode | `~/.config/opencode/skills/forgejo-cli/` (also reads `~/.claude/skills/` and `~/.agents/skills/`) | `<repo>/.opencode/skills/forgejo-cli/` (also reads `.claude/skills/`, `.agents/skills/`) |
| Other Agent Skills clients | their documented skills directory (`.agents/skills/` is the cross-tool convention) | same |

```bash
# example: share one copy between Claude Code, Codex and OpenCode
mkdir -p ~/.agents/skills
cp -R /path/to/forgejo-cli-skill/skills/forgejo-cli ~/.agents/skills/forgejo-cli
ln -s ~/.agents/skills/forgejo-cli ~/.claude/skills/forgejo-cli     # Claude Code (if you want it there too)
chmod +x ~/.agents/skills/forgejo-cli/scripts/*.sh
```

Notes
- Claude Code: restart the session (or `/skills` to list) to pick it up; invoke implicitly by task or by naming the skill.
- Codex: new/edited skills appear after restarting Codex; list with `/skills`; call explicitly with `$forgejo-cli`. Older Codex builds read `~/.codex/skills/` (legacy).
- OpenCode: the agent loads it through its `skill` tool on demand; project paths are searched upward to the git root.
- The paths above come from the agents' public documentation (checked via search summaries, not by running those agents here); verify them for your version.
- `skills/forgejo-cli/scripts/fj-preflight.sh` and `skills/forgejo-cli/scripts/fj-command-tree.sh` are read-only helpers; agents without shell access can ignore them.
- After upgrading `fj`: `skills/forgejo-cli/scripts/fj-command-tree.sh --check skills/forgejo-cli/references/command-reference.md` reports command paths that the reference does not mention.

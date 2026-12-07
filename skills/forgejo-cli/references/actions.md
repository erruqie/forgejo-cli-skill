# Actions (CI): runs, dispatch, variables, secrets

Group options `-R`/`-r` work in any position; use `-H HOST ... -r OWNER/REPO`. Only repo-level scope exists in fj (no org/user-level variables or secrets, no logs, no cancel/re-run).

## Runs and status

```bash
fj -H HOST actions tasks -r OWNER/REPO [-p N]      # 20 per page, newest first
```
Output (verified shape): `N tasks` then `#RUN (sha10) STATUS WORKFLOW-NAME DURATION (event): title`. STATUS (minimal mode) is the raw state: `success|failure|cancelled|waiting|running|skipped|blocked`. Error `not found` = Actions disabled for the repo (`fj repo units REPO actions -e true` to enable, owner decision) **[V: 404 seen on a repo without Actions]**.
Per-PR CI: `fj pr status OWNER/REPO#N [--wait]` (commit statuses). Logs are not available: give the user the URL `https://HOST/OWNER/REPO/actions`.

## Dispatch a workflow (write; triggers CI)

```bash
fj -H HOST actions dispatch -r OWNER/REPO ci.yml main -I version=1.2 -I dry_run=true
```
`NAME` is the workflow **file name**, `REF` a branch/tag. Inputs `key=value` (repeat `-I`). The workflow must declare `on: workflow_dispatch`. Success message names workflow/ref/number of inputs; no run id is returned: note the top run number from `actions tasks` before dispatching, then confirm a higher-numbered entry (status waiting/running) appears; a concurrent push can create another run, so match the workflow name and event (`workflow_dispatch`). Ask before dispatching deploy/release workflows.

## Variables (plain text, not secret)

```bash
fj -H HOST actions variables list -r OWNER/REPO [-v]
fj -H HOST actions variables create -r OWNER/REPO MY_VAR "value"        # error if it exists
fj -H HOST actions variables create -r OWNER/REPO MY_VAR "new" --force  # create-or-update
fj -H HOST actions variables delete -r OWNER/REPO MY_VAR                 # no confirm
```
Omitting the value opens the editor. Server usually returns empty values in `list`, so you may only see names. Verify with `list`.

## Secrets (write; sensitive)

```bash
fj -H HOST actions secrets list -r OWNER/REPO               # "(created) NAME"; values are never readable
fj -H HOST actions secrets create -r OWNER/REPO NAME "$VALUE_FROM_ENV"
fj -H HOST actions secrets delete -r OWNER/REPO NAME         # no confirm
```
Facts (source): `create` is a PUT = **create-or-overwrite silently**; DATA is a positional argument; there is **no stdin or file mode and no editor mode**.
Rules for agents:
1. Never ask for the secret value in chat; never echo it; never read it from files you were not told to use.
2. Preferred: the user sets it in the web UI (`https://HOST/OWNER/REPO/settings/actions/secrets`) or runs the command themselves.
3. If the user explicitly wants you to run it and the value is already in an environment variable they exported (e.g. `$DEPLOY_KEY`), reference it as `"$DEPLOY_KEY"` so it is not typed into the transcript or history. Tell them it is briefly visible in the process list (`ps`) of that machine.
4. Before overwriting, `secrets list` to see whether NAME exists and tell the user it will be replaced.
5. Verify only by `secrets list` (name + created time). Never try to "read back".
6. Do not put secrets into variables (variables are readable by anyone with repo access).

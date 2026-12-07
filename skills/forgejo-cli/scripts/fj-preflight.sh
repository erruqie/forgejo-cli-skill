#!/usr/bin/env bash
# fj-preflight.sh - READ-ONLY preflight for the forgejo-cli skill.
#
# Prints: fj version, hosts you are logged into (names only; keys.json is never read),
# git remotes of the working directory (credentials in URLs are masked), the upstream
# remote of the current branch, and `fj whoami` for the host that fj would use.
#
# Usage: fj-preflight.sh [-H host] [-R remote] [-C dir]
#   -H host    Forgejo host to check (same as fj --host)
#   -R remote  local git remote name to resolve the host from (passed to `fj whoami -r`)
#   -C dir     directory to inspect (default: current directory)
#
# Exit codes: 0 ok, 1 fj missing or whoami failed, 2 bad usage.

TESTED_VERSION="0.7"
host=""; remote=""; dir="."

while getopts "H:R:C:h" opt; do
  case "$opt" in
    H) host=$OPTARG ;;
    R) remote=$OPTARG ;;
    C) dir=$OPTARG ;;
    *) sed -n '2,15p' "$0"; exit 2 ;;
  esac
done

if ! command -v fj >/dev/null 2>&1; then
  echo "ERROR: fj not found on PATH. Install forgejo-cli (https://codeberg.org/forgejo-contrib/forgejo-cli)." >&2
  exit 1
fi

echo "== fj"
ver=$(fj version 2>&1 | head -n1)
echo "$ver  ($(command -v fj))"
case "$ver" in
  *" v$TESTED_VERSION."*) ;;
  *) echo "WARN: skill verified against fj v$TESTED_VERSION.x; check syntax with 'fj <cmd> --help' or run scripts/fj-command-tree.sh" ;;
esac

echo
echo "== logged-in hosts (fj auth list)"
fj auth list 2>&1 | sed 's/^/  /'

echo
echo "== git remotes in: $dir"
auth_hosts=$(fj auth list 2>/dev/null)
if git -C "$dir" rev-parse --is-inside-work-tree >/dev/null 2>&1; then
  branch=$(git -C "$dir" branch --show-current 2>/dev/null)
  upstream=$(git -C "$dir" rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>/dev/null)
  echo "  current branch: ${branch:-<detached>}   upstream: ${upstream:-<none>}"
  n=0
  while read -r name url _; do
    [ -z "$name" ] && continue
    n=$((n+1))
    masked=$(printf '%s' "$url" | sed -E 's#(://)[^/@]*@#\1***@#')
    case "$url" in
      *://*) h=${url#*://}; h=${h#*@}; h=${h%%/*}; h=${h%%:*} ;;
      *)     h=${url#*@}; h=${h%%:*} ;;   # scp-like: git@host:owner/repo.git
    esac
    note=""
    case "$h" in
      github.com|gitlab.com|bitbucket.org|*.github.com) note="NOT FORGEJO - fj would call it anyway and fail (410 Gone)" ;;
      *) if printf '%s\n' "$auth_hosts" | grep -qxF "$h"; then note="logged in"; else note="host not in 'fj auth list' (anonymous requests)"; fi ;;
    esac
    printf '  %-12s %s   [%s]\n' "$name" "$masked" "$note"
  done < <(git -C "$dir" remote -v | awk '/\(fetch\)$/ {print $1, $2}')
  if [ "$n" -gt 1 ] && [ -z "$upstream" ] && [ -z "$host" ] && [ -z "$remote" ]; then
    echo "  WARN: several remotes and no upstream: fj cannot auto-detect; pass -H HOST or -R REMOTE and an explicit repo."
  fi
  if [ "$n" -eq 0 ]; then echo "  (no remotes: pass -H HOST and an explicit repo)"; fi
else
  echo "  not a git work tree: always pass -H HOST and an explicit repo"
fi

echo
echo "== fj whoami"
args=(-C "$dir")
[ -n "$host" ] && args+=(-H "$host")
who=(whoami)
[ -n "$remote" ] && who+=(-r "$remote")
if out=$(fj "${args[@]}" "${who[@]}" 2>&1); then
  echo "  $out"
else
  echo "  FAILED:"; printf '%s\n' "$out" | sed 's/^/  /' | head -n 8
  exit 1
fi

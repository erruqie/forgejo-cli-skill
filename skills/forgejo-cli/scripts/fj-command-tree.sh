#!/usr/bin/env bash
# fj-command-tree.sh - print every fj command path found in the INSTALLED binary
# (walks `fj ... --help`, read-only). Use it to detect drift from references/command-reference.md.
#
# Usage:
#   fj-command-tree.sh                 # list command paths, one per line, then a summary
#   fj-command-tree.sh --check FILE    # also report paths missing from FILE (a markdown file
#                                      # that mentions commands as `fj group sub`)
# Works with bash 3.2+ (macOS default).

check_file=""
if [ "$1" = "--check" ]; then check_file=$2; fi

command -v fj >/dev/null 2>&1 || { echo "fj not found" >&2; exit 1; }

list_subs() {
  # prints names of subcommands from `Commands:` section of help text on stdin
  awk '
    /^Commands:/ {in_cmds=1; next}
    in_cmds && /^$/ {exit}
    in_cmds && /^  [^ ]/ {print $1}
  ' | grep -vx 'help'
}

paths=""
walk() {
  local prefix="$1" help sub
  help=$(fj $prefix --help 2>&1)
  for sub in $(printf '%s\n' "$help" | list_subs); do
    local p="${prefix:+$prefix }$sub"
    paths="${paths}fj $p"$'\n'
    walk "$p"
  done
}
walk ""

printf '%s' "$paths"
total=$(printf '%s' "$paths" | grep -c '^fj')
echo "# $total command paths in $(fj version | head -n1)"

if [ -n "$check_file" ]; then
  missing=0
  while IFS= read -r p; do
    [ -z "$p" ] && continue
    if ! grep -qF "\`$p\`" "$check_file" && ! grep -qF "$p " "$check_file"; then
      echo "MISSING in $check_file: $p"; missing=$((missing+1))
    fi
  done <<< "$paths"
  echo "# missing: $missing"
  [ "$missing" -eq 0 ]
fi

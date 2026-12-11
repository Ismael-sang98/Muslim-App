#!/usr/bin/env bash
# Prints the Dart files (one per line) covered by the migrated-path checks.
# Until the final slice, only paths listed in scripts/migrated_paths.txt are
# checked (docs/06_CODING_RULES.md §5). Generated files are always excluded.
set -euo pipefail
cd "$(dirname "$0")/.."
list="scripts/migrated_paths.txt"
[ -f "$list" ] || exit 0
while IFS= read -r entry || [ -n "$entry" ]; do
  entry="${entry%%#*}"
  entry="$(echo "$entry" | xargs)"
  [ -z "$entry" ] && continue
  if [ -d "$entry" ]; then
    find "$entry" -name '*.dart'
  elif [ -f "$entry" ]; then
    echo "$entry"
  else
    echo "migrated_paths.txt: '$entry' not found" >&2
    exit 1
  fi
done < "$list" | grep -v -E '\.g\.dart$|/app_localizations[a-z_]*\.dart$' | sort -u || true

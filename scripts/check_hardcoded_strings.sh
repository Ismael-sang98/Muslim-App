#!/usr/bin/env bash
# C9/C10 — no hard-coded visible string, no design literal outside core/theme/
# (heuristic, migrated paths only).
set -euo pipefail
cd "$(dirname "$0")/.."
status=0
while IFS= read -r file; do
  [ -z "$file" ] && continue
  if grep -n -E "Text\(\s*'|title: '" "$file"; then
    echo "check_hardcoded_strings: $file: visible string must come from AppLocalizations"
    status=1
  fi
  case "$file" in
    lib/core/theme/*) ;;
    *)
      if grep -n -E "Color\(0x|BorderRadius\.circular\([0-9]|fontSize: [0-9]" "$file"; then
        echo "check_hardcoded_strings: $file: design literal must live in lib/core/theme/"
        status=1
      fi
      ;;
  esac
done < <(./scripts/_migrated_files.sh)
[ "$status" -eq 0 ] && echo "check_hardcoded_strings: OK"
exit "$status"

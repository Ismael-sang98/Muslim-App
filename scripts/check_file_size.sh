#!/usr/bin/env bash
# C3 — at most 300 lines per Dart file (all of lib/).
set -euo pipefail
cd "$(dirname "$0")/.."
max=300
status=0
while IFS= read -r file; do
  [ -z "$file" ] && continue
  lines=$(wc -l < "$file" | tr -d ' ')
  if [ "$lines" -gt "$max" ]; then
    echo "check_file_size: $file has $lines lines (max $max)"
    status=1
  fi
done < <(./scripts/_checked_files.sh)
[ "$status" -eq 0 ] && echo "check_file_size: OK"
exit "$status"

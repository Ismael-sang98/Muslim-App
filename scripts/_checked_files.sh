#!/usr/bin/env bash
# Prints the Dart files (one per line) covered by the quality checks: all of
# lib/ since the final slice (docs/06_CODING_RULES.md §5). Generated files
# (`*.g.dart`, gen-l10n output) are excluded.
set -euo pipefail
cd "$(dirname "$0")/.."
find lib -name '*.dart' | grep -v -E '\.g\.dart$|/app_localizations[a-z_]*\.dart$' | sort

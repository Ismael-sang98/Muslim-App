#!/usr/bin/env bash
# Quality gate — docs/06_CODING_RULES.md §5. Must be green before ticking a
# box in docs/07_IMPLEMENTATION_PLAN.md, committing or pushing.
set -euo pipefail
cd "$(dirname "$0")/.."
flutter pub get
flutter gen-l10n
dart run build_runner build --delete-conflicting-outputs
if [ "${CI:-false}" = "true" ]; then   # en local, les fichiers régénérés sont simplement à commiter
  git diff --exit-code -- lib/l10n lib/core/hive/models || { echo "Generated files are stale: commit them."; exit 1; }
fi
dart format --output=none --set-exit-if-changed lib test
flutter analyze --fatal-infos --fatal-warnings
./scripts/check_file_size.sh
./scripts/check_layers.sh
./scripts/check_hardcoded_strings.sh
flutter test --test-randomize-ordering-seed random

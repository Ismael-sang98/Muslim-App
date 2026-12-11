#!/usr/bin/env bash
# C4 — dependency direction presentation → application → domain ← data;
# MethodChannel only in core/platform/ (migrated paths only).
set -euo pipefail
cd "$(dirname "$0")/.."
status=0
fail() { echo "check_layers: $1"; status=1; }
while IFS= read -r file; do
  [ -z "$file" ] && continue
  case "$file" in
    */domain/*)
      if grep -n -E "^import '(package:flutter/|package:hive|package:dio|package:flutter_riverpod|package:riverpod|dart:io)" "$file"; then
        fail "$file: domain/ must not import Flutter, Hive, Dio, Riverpod or dart:io"
      fi
      if grep -n "DateTime.now()" "$file"; then
        fail "$file: domain/ must not call DateTime.now() (inject now/Clock)"
      fi
      ;;
  esac
  case "$file" in
    */presentation/*)
      if grep -n -E "^import '.*/data/" "$file"; then
        fail "$file: presentation/ must not import data/"
      fi
      ;;
  esac
  case "$file" in
    lib/core/platform/*) ;;
    *)
      if grep -n "MethodChannel(" "$file"; then
        fail "$file: MethodChannel only allowed in lib/core/platform/"
      fi
      ;;
  esac
done < <(./scripts/_migrated_files.sh)
[ "$status" -eq 0 ] && echo "check_layers: OK"
exit "$status"

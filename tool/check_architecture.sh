#!/usr/bin/env bash
set -euo pipefail

presentation_files=(
  lib/features/*/presentation/pages/*.dart
  lib/features/*/presentation/widgets/*.dart
)

if rg -n "package:http|shared/services|core/network|/data/" "${presentation_files[@]}"; then
  echo "Architecture check failed: presentation must not depend on infrastructure or data implementations." >&2
  exit 1
fi

domain_files=(lib/features/*/domain/*.dart)
if rg -n "package:flutter|flutter_riverpod|package:http|shared_preferences" "${domain_files[@]}"; then
  echo "Architecture check failed: domain code must remain framework and infrastructure independent." >&2
  exit 1
fi

echo "Architecture dependency checks passed."

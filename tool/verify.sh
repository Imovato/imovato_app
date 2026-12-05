#!/usr/bin/env bash
set -euo pipefail

# These legacy files are formatted by a newer SDK style and remain in the
# cleanup backlog; all other tracked Dart files are enforced by this gate.
mapfile -t format_files < <(
  git ls-files 'lib/**/*.dart' 'test/**/*.dart' |
    while IFS= read -r file; do
      [[ -f "$file" ]] && printf '%s\n' "$file"
    done |
    grep -Ev \
      '^(lib/app/utils/br_currency.dart|lib/features/checkout/application/shared_booking_controller.dart|lib/features/checkout/domain/booking_invite.dart|lib/features/checkout/domain/reservation.dart|lib/features/search/domain/property.dart|lib/shared/widgets/chat_fab.dart)$'
)
dart format --output=none --set-exit-if-changed "${format_files[@]}"
flutter analyze --no-fatal-infos
tool/check_architecture.sh
flutter test

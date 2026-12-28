#!/bin/sh
# Stops a release build that would reach learners in English only. Android and
# iPhone builds both run this. See docs/LOCAL_SETUP.md.
cd "$(dirname "$0")/.." || exit 1
for file in lib/l10n/app_bo.arb lib/l10n/app_zh.arb lib/l10n/app_vi.arb \
  assets/licences/translations_version.txt; do
  if [ ! -s "$file" ]; then
    echo "error: The translations are missing. Run: make pull_translations" >&2
    exit 1
  fi
done

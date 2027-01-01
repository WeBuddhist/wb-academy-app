# Uses the Flutter from your PATH, or else the one Android Studio uses.
FLUTTER := $(or $(shell command -v flutter),$(shell sed -n 's/^flutter.sdk=//p' android/local.properties 2>/dev/null)/bin/flutter)
DART := $(dir $(FLUTTER))dart

.PHONY: check check_before_push database device_test pull_translations

# Everything that must pass before a push. GitHub runs it too.
check:
	@tool/require_translations.sh
	@$(DART) format --output=none --set-exit-if-changed lib test integration_test tool \
		|| { echo 'Correct the format with: dart format lib test integration_test tool' >&2; exit 1; }
	@$(FLUTTER) analyze
	@command -v node > /dev/null || { echo 'Install Node first: docs/LOCAL_SETUP.md' >&2; exit 1; }
	@node --test --test-reporter=dot test/lesson/lesson_page_test.mjs test/lesson/video_page_test.mjs
	@$(FLUTTER) test

# Makes Git run `make check` before each push from this copy.
check_before_push:
	@git config core.hooksPath .githooks
	@echo 'Git now runs "make check" before each push.'

# Writes the code that belongs to the tables in lib/core/database.dart.
database:
	@$(DART) run build_runner build

# Signs in and reads lessons on every open emulator and simulator, with its real
# storage and web view. For one:
#   make device_test DEVICE=<its id>
device_test:
	@FLUTTER='$(FLUTTER)' tool/device_test.sh $(DEVICE)

# Brings the newest translations. For those of an earlier release:
#   make pull_translations REVISION=<its version>
pull_translations:
	@$(DART) tool/pull_translations.dart $(REVISION)
	@$(FLUTTER) gen-l10n > /dev/null

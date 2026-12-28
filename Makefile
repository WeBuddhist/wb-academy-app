# Uses the Flutter from your PATH, or else the one Android Studio uses.
FLUTTER := $(or $(shell command -v flutter),$(shell sed -n 's/^flutter.sdk=//p' android/local.properties 2>/dev/null)/bin/flutter)
DART := $(dir $(FLUTTER))dart

.PHONY: pull_translations

# Brings the newest translations. For those of an earlier release:
#   make pull_translations REVISION=<its version>
pull_translations:
	@$(DART) tool/pull_translations.dart $(REVISION)
	@$(FLUTTER) gen-l10n > /dev/null

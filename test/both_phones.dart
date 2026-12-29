import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:wb_academy/core/parts/app_icon.dart';
import 'package:wb_academy/core/parts/buttons.dart';

/// Runs a test once as on Android and once as on an iPhone, which look
/// different. Give it as the `variant` of the test.
const bothPhones = TargetPlatformVariant({
  TargetPlatform.android,
  TargetPlatform.iOS,
});

final onIPhone = TargetPlatformVariant.only(TargetPlatform.iOS);

/// [icon] as it looks on either phone.
Finder findAppIcon(AppIcon icon) => find.byWidgetPredicate(
  (it) => it is Icon && (it.icon == icon.material || it.icon == icon.cupertino),
  description: 'the icon "${icon.name}"',
);

/// The icon to press that a screen reader calls [label].
Finder iconAction(String label) => find.byWidgetPredicate(
  (it) => it is IconAction && it.label == label,
  description: 'the icon to press "$label"',
);

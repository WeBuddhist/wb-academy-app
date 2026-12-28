import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/texts.dart';

/// Shows the web page at [address] in the phone's browser, on top of the app.
Future<void> openPage(BuildContext context, Uri address) async {
  final messenger = ScaffoldMessenger.of(context);
  final problem = Texts.of(context).coreErrorUnknownError;
  try {
    // An iPhone answers false if the page is closed before it has loaded, which
    // is no problem.
    await launchUrl(address, mode: LaunchMode.inAppBrowserView);
  } on PlatformException {
    // Such as a phone without a browser.
    messenger.showSnackBar(SnackBar(content: Text(problem)));
  }
}

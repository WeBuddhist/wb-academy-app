import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

import '../l10n/texts.dart';
import 'parts/ask.dart';

/// Shows the web page at [address] in the phone's browser, on top of the app.
/// For another kind of address, such as someone's email, opens the app for it.
Future<void> openPage(BuildContext context, Uri address) async {
  try {
    // An iPhone answers false if the page is closed before it has loaded, which
    // is no problem.
    await launchUrl(
      address,
      mode: address.isScheme('http') || address.isScheme('https')
          ? LaunchMode.inAppBrowserView
          : LaunchMode.externalApplication,
    );
  } on PlatformException catch (error) {
    // An iPhone also reports a page that doesn't load. The browser is open then,
    // and says so itself.
    if (error.code == 'Error') return;
    // Such as a phone without a browser.
    if (context.mounted) tell(context, Texts.of(context).coreErrorUnknownError);
  }
}

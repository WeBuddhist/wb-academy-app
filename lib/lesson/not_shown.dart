import 'package:material_ui/material_ui.dart';

import '../core/open_in_browser.dart';
import '../l10n/texts.dart';

/// Stands in for a lesson that the app can't show.
class NotShown extends StatelessWidget {
  const NotShown(this.browserPage, {super.key});

  /// Where it is on the website.
  final Uri? browserPage;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final textTheme = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          spacing: 12,
          children: [
            Text(
              texts.courseNotAvaliableTitle,
              style: textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            Text(
              texts.courseNotAvaliableDescription,
              textAlign: TextAlign.center,
            ),
            if (browserPage case final page?) OpenInBrowser(page),
          ],
        ),
      ),
    );
  }
}

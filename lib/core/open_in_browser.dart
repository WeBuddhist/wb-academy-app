import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'open_page.dart';
import 'parts/buttons.dart';

/// Leads to the web page at [page], for what the app can't show.
class OpenInBrowser extends StatelessWidget {
  const OpenInBrowser(this.page, {super.key});

  final Uri page;

  @override
  Widget build(BuildContext context) => LinkButton(
    onPressed: () => openPage(context, page),
    child: Text(Texts.of(context).courseNotAvaliableButton),
  );
}

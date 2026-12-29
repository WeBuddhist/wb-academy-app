import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../brand.dart';
import '../motion.dart';
import 'app_icon.dart';
import 'cupertino_rows.dart';
import 'look.dart';
import 'next_page.dart';

/// Shows the licences of everything the app is made with. [from] is the name of
/// the page that leads there.
Future<void> showLicences(BuildContext context, {required String from}) async {
  if (usesCupertino(context)) {
    await Navigator.of(context)
        .push(CupertinoPageRoute<void>(builder: (_) => _LicencesPage(from)));
  } else {
    // Flutter's own. It has none for an iPhone.
    showLicensePage(context: context);
  }
}

/// What the app is made with, each by its name.
class _LicencesPage extends StatefulWidget {
  const _LicencesPage(this.from);

  final String from;

  @override
  State<_LicencesPage> createState() => _LicencesPageState();
}

class _LicencesPageState extends State<_LicencesPage> {
  /// With the name of what each is for, in order.
  final Future<List<(String, List<LicenseEntry>)>> _licences = _load();

  static Future<List<(String, List<LicenseEntry>)>> _load() async {
    final licences = <String, List<LicenseEntry>>{};
    await for (final licence in LicenseRegistry.licenses) {
      for (final name in licence.packages) {
        (licences[name] ??= []).add(licence);
      }
    }
    final names = licences.keys.toList()
      ..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
    return [for (final name in names) (name, licences[name]!)];
  }

  @override
  Widget build(BuildContext context) {
    final words = MaterialLocalizations.of(context);
    final title = words.licensesPageTitle;
    final card = BoxDecoration(
      color: Theme.of(context).colorScheme.surfaceContainer,
      borderRadius: Brand.cardCorners,
    );
    return FutureBuilder(
      future: _licences,
      builder: (context, snapshot) => NextPage(
        from: widget.from,
        title: title,
        slivers: (sides) => [
          if (snapshot.data case final licences?)
            SliverPadding(
              padding: sides.copyWith(top: 8),
              sliver: DecoratedSliver(
                decoration: card,
                // There are hundreds, so only those on the screen are made.
                sliver: SliverList.separated(
                  itemCount: licences.length,
                  separatorBuilder: (_, _) =>
                      const Divider(height: 1, indent: 16),
                  itemBuilder: (context, index) {
                    final (name, texts) = licences[index];
                    final row = CupertinoRow(
                      title: Text(name),
                      value: Text(
                        words.licensesPackageDetailText(texts.length),
                      ),
                      valueBelow: true,
                      trailing: AppIcon.leadsOn,
                      onTap: () => Navigator.of(context).push(
                        CupertinoPageRoute<void>(
                          builder: (_) =>
                              _LicencePage(name, texts, from: title),
                        ),
                      ),
                    );
                    // The colour of a pressed row keeps to the corners.
                    return ClipRRect(
                      borderRadius: BorderRadius.vertical(
                        top: index == 0
                            ? Brand.cardCorners.topLeft
                            : Radius.zero,
                        bottom: index == licences.length - 1
                            ? Brand.cardCorners.bottomLeft
                            : Radius.zero,
                      ),
                      child: row,
                    );
                  },
                ),
              ),
            )
          else
            SliverPadding(
              padding: sides.copyWith(top: 8),
              sliver: SliverToBoxAdapter(
                child: Semantics(
                  label: Texts.of(context).coreAccessibilityPleaseWait,
                  child: Breathing(
                    child: SizedBox(
                      height: 480,
                      child: DecoratedBox(decoration: card),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// The licences of one thing the app is made with.
class _LicencePage extends StatelessWidget {
  _LicencePage(this.name, List<LicenseEntry> licences, {required this.from})
    : _paragraphs = [
        for (final (index, licence) in licences.indexed) ...[
          if (index > 0) null,
          ...licence.paragraphs,
        ],
      ];

  final String name;
  final String from;

  /// With null between two licences.
  final List<LicenseParagraph?> _paragraphs;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return NextPage(
      from: from,
      slivers: (sides) => [
        SliverPadding(
          padding: sides.copyWith(bottom: 8),
          sliver: SliverToBoxAdapter(
            child: Semantics(
              header: true,
              child: Text(name, style: text.headlineSmall),
            ),
          ),
        ),
        SliverPadding(
          padding: sides,
          sliver: SliverList.builder(
            itemCount: _paragraphs.length,
            itemBuilder: (_, index) {
              final paragraph = _paragraphs[index];
              if (paragraph == null) return const Divider(height: 48);
              final centred =
                  paragraph.indent == LicenseParagraph.centeredIndent;
              return Padding(
                padding: EdgeInsetsDirectional.only(
                  top: 8,
                  start: centred ? 0 : 16.0 * paragraph.indent,
                ),
                child: Text(
                  paragraph.text,
                  style: centred ? text.titleSmall : text.bodyMedium,
                  textAlign: centred ? TextAlign.center : null,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

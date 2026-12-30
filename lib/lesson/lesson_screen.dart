import 'package:material_ui/material_ui.dart';

import '../core/parts/heading.dart';
import '../core/parts/next_page.dart';
import '../core/parts/page_body.dart';
import '../core/theme.dart';
import '../course/contents.dart';

/// Placeholder until lessons are built in step 3 of the plan. It only says which
/// one was opened.
class LessonScreen extends StatelessWidget {
  const LessonScreen(this.place, {required this.from, super.key});

  static Route<void> route(Place place, {required String from}) =>
      MaterialPageRoute(builder: (_) => LessonScreen(place, from: from));

  final Place place;

  /// The name of the page before.
  final String from;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return NextPage(
      from: from,
      slivers: (sides) => [
        PagePart(
          sides: sides,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Text(
                place.subsection.name,
                style: textTheme.titleMedium!.forNames.copyWith(
                  color: colors.onSurfaceVariant,
                ),
              ),
              Heading(
                child: Text(place.unit.name, style: textTheme.headlineMedium),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

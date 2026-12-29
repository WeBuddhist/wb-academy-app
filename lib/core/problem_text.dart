import 'package:material_ui/material_ui.dart';

import 'announce.dart';

/// Says why something didn't work.
class ProblemText extends StatelessWidget {
  const ProblemText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 18),
    child: AnnouncedText(
      message,
      style: TextStyle(color: Theme.of(context).colorScheme.error),
    ),
  );
}

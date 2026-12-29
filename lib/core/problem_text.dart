import 'package:material_ui/material_ui.dart';

import 'announce.dart';
import 'motion.dart';

/// Says why something didn't work.
class ProblemText extends StatelessWidget {
  const ProblemText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.error;
    return Appear(
      child: Padding(
        padding: const EdgeInsets.only(top: 18),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            Icon(Icons.error_outline, color: color, size: 20),
            Expanded(
              child: AnnouncedText(message, style: TextStyle(color: color)),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../l10n/texts.dart';
import 'announce.dart';
import 'motion.dart';
import 'parts/app_icon.dart';
import 'parts/buttons.dart';
import 'parts/wait.dart';
import 'problem.dart';
import 'server/server_connection.dart';

/// Says why the newest answer isn't here. It stays while the app tries again.
class ProblemCard extends StatelessWidget {
  const ProblemCard(
    this.problem, {
    required this.busy,
    required this.onTryAgain,
    super.key,
  });

  final Problem problem;
  final bool busy;
  final VoidCallback onTryAgain;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final colors = Theme.of(context).colorScheme;
    final why = problem.explain(texts);
    return Appear(
      child: Card(
        // Android says only what is new to it, and the card stays the same.
        semanticContainer: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 8, 8),
          child: Row(
            spacing: 12,
            children: [
              Icon(
                (problem == ServerFailure.offline
                        ? AppIcon.offline
                        : AppIcon.problem)
                    .of(context),
                color: colors.error,
              ),
              Expanded(
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    // Said again if trying again didn't help.
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: busy ? Text(why) : AnnouncedText(why),
                    ),
                    LinkButton(
                      onPressed: busy ? null : onTryAgain,
                      child: busy
                          ? const Wait()
                          : Text(texts.coreViewSnackbarTryAgainBtn),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

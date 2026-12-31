import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/open_page.dart';
import '../core/parts/ask.dart';
import '../core/parts/buttons.dart';
import '../core/parts/wait.dart';
import '../core/problem_card.dart';
import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import '../core/web_pages.dart';
import '../l10n/texts.dart';
import 'lesson_view_cubit.dart';

/// Shows a lesson as the web page at [address], which the server makes of it.
/// Its links open in the browser.
class LessonView extends StatelessWidget {
  const LessonView(
    this.address, {
    required this.browserPage,
    required this.onComplete,
    required this.onUnsent,
    super.key,
  });

  final Uri address;

  /// Where the lesson is on the website, for if it doesn't open here.
  final Uri? browserPage;

  /// Called with the id of each block that the learner completes here. It can
  /// still come shortly after they left.
  final void Function(String block) onComplete;

  /// Called when the learner fills in something that would be lost if they left,
  /// and with false when nothing is.
  final void Function(bool isUnsent) onUnsent;

  @override
  Widget build(BuildContext context) => BlocProvider(
    create: (_) => LessonViewCubit(
      context.read<WebPages>(),
      context.read<ServerClient>().webSession,
      address,
      onComplete: onComplete,
      onUnsent: onUnsent,
      onLink: (address) {
        if (context.mounted) openPage(context, address);
      },
      onFailure: (problem) {
        if (context.mounted) tell(context, problem.explain(Texts.of(context)));
      },
      tell: (message) async {
        if (context.mounted) await tell(context, message);
      },
      ask: (question) async => context.mounted && await _ask(context, question),
    )..open(),
    child: _Page(browserPage),
  );

  /// Asks what the page asks. Answers whether the learner agrees.
  static Future<bool> _ask(BuildContext context, String question) async =>
      await offer(
        context,
        message: question,
        answers: {
          true: MaterialLocalizations.of(context).okButtonLabel,
          false: Texts.of(context).coreAlertCancel,
        },
      ) ??
      false;
}

class _Page extends StatefulWidget {
  const _Page(this.browserPage);

  final Uri? browserPage;

  @override
  State<_Page> createState() => _PageState();
}

class _PageState extends State<_Page> {
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ThemeData(:brightness, :colorScheme) = Theme.of(context);
    context.read<LessonViewCubit>().look(
      background: colorScheme.surface,
      isDark: brightness == Brightness.dark,
      textScale: MediaQuery.textScalerOf(context).scale(16) / 16,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<LessonViewCubit>();
    final LessonViewState(:isShown, :busy, :problem) = cubit.state;
    return Stack(
      fit: StackFit.expand,
      children: [
        WebViewWidget(controller: cubit.view),
        // Until then it can be the server's page about what isn't there.
        if (!isShown)
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: problem == null
                  ? const _PageOutline()
                  : Column(
                      children: [
                        ProblemCard(
                          problem,
                          busy: busy,
                          onTryAgain: cubit.open,
                        ),
                        if (widget.browserPage case final page?
                            when problem != ServerFailure.offline)
                          OpenInBrowser(page),
                      ],
                    ),
            ),
          ),
      ],
    );
  }
}

/// Leads to a lesson on the website, at [page].
class OpenInBrowser extends StatelessWidget {
  const OpenInBrowser(this.page, {super.key});

  final Uri page;

  @override
  Widget build(BuildContext context) => LinkButton(
    onPressed: () => openPage(context, page),
    child: Text(Texts.of(context).courseNotAvaliableButton),
  );
}

/// Where the text will be, while the app waits for it.
class _PageOutline extends StatelessWidget {
  const _PageOutline();

  @override
  Widget build(BuildContext context) => Outline(
    child: Column(
      spacing: 16,
      children: [
        for (final width in [1.0, 0.95, 1.0, 0.6, 1.0, 0.9, 0.4])
          OutlineBlock(width: width, height: 14),
      ],
    ),
  );
}

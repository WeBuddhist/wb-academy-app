import 'dart:async';
import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/choose.dart';
import '../core/parts/filled_page.dart';
import '../core/parts/heading.dart';
import '../core/parts/pressable.dart';
import '../core/settings/preferences_cubit.dart';
import '../core/theme.dart';
import '../l10n/texts.dart';
import 'playback.dart';
import 'transcript.dart';
import 'transcript_cubit.dart';
import 'transcript_languages.dart';
import 'video_cubit.dart';

/// The transcript of the video, and the way to another language if there is one.
class TranscriptView extends StatelessWidget {
  const TranscriptView({super.key});

  Future<void> _chooseLanguage(BuildContext context) async {
    final cubit = context.read<TranscriptCubit>();
    final preferences = context.read<PreferencesCubit>();
    final chosen = await choose(
      context,
      title: Texts.of(context).courseSubtitlesTitle,
      options: {
        for (final language in cubit.state.all.keys)
          language: _name(context, language),
      },
      current: cubit.state.language,
    );
    if (chosen == null) return;
    preferences.chooseTranscriptLanguage(chosen);
    if (!cubit.isClosed) cubit.choose(chosen);
  }

  static Text _name(BuildContext context, String language) =>
      Text(transcriptLanguageName(language), style: const TextStyle().forNames);

  @override
  Widget build(BuildContext context) {
    final TranscriptState(:all, :language, :lines) = context
        .watch<TranscriptCubit>()
        .state;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FilledPage.beside(
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 4, 8, 4),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Heading.ofPart(
                    child: Text(
                      Texts.of(context).courseSubtitlesTitle,
                      style: Theme.of(context).textTheme.titleSmall,
                    ),
                  ),
                ),
                if (all.length > 1)
                  LinkButton(
                    icon: AppIcon.language,
                    onPressed: () => _chooseLanguage(context),
                    child: _name(context, language!),
                  ),
              ],
            ),
          ),
        ),
        // A new one begins where the video is.
        Expanded(child: _Lines(lines, key: ObjectKey(lines))),
      ],
    );
  }
}

/// The [lines], which move with the video.
class _Lines extends StatefulWidget {
  const _Lines(this.lines, {super.key});

  final List<TranscriptLine> lines;

  @override
  State<_Lines> createState() => _LinesState();
}

class _LinesState extends State<_Lines> {
  /// How far down the line that is spoken stays, as a part of the height. What
  /// was said before remains in sight.
  static const _height = 0.3;

  /// How long the lines stay where the learner moved them, while the video plays.
  static const _patience = Duration(seconds: 3);

  final _scroll = ScrollController();
  final _spokenLine = GlobalKey();
  final _middle = GlobalKey();

  late int _spoken = _spokenAt(context.read<VideoCubit>().state.position);

  /// The line that the list is built from, up and down. With some thousand lines,
  /// only those in sight are built, so this is the only way to one far away.
  late int _from = max(0, _spoken);

  /// Runs for as long as the lines stay.
  Timer? _staying;

  /// Whether the learner is moving the lines now.
  bool _isMoving = false;

  @override
  void initState() {
    super.initState();
    _jump();
  }

  @override
  void dispose() {
    _staying?.cancel();
    _scroll.dispose();
    super.dispose();
  }

  int _spokenAt(Duration position) =>
      widget.lines.lastIndexWhere((line) => line.start <= position);

  void _follow(Duration position) {
    final spoken = _spokenAt(position);
    if (spoken == _spoken) return;
    setState(() => _spoken = spoken);
    if (!_isMoving && _staying == null) _goToSpoken();
  }

  void _goToSpoken() {
    // Someone with a screen reader would lose their place.
    if (MediaQuery.accessibleNavigationOf(context)) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_spokenLine.currentContext case final line?) {
        unawaited(
          Scrollable.ensureVisible(
            line,
            alignment: _height,
            duration: motion(context, gentle),
            curve: Curves.easeOutCubic,
          ),
        );
      } else {
        setState(() => _from = max(0, _spoken));
        _jump();
      }
    });
  }

  /// Goes to the line that the list is built from.
  void _jump() => WidgetsBinding.instance.addPostFrameCallback((_) {
    if (!mounted || !_scroll.hasClients) return;
    final position = _scroll.position;
    _scroll.jumpTo(
      max(position.minScrollExtent, -_height * position.viewportDimension),
    );
  });

  bool _onMoved(UserScrollNotification moved) {
    _isMoving = moved.direction != ScrollDirection.idle;
    _staying?.cancel();
    _staying = _isMoving
        ? null
        : Timer(_patience, () {
            _staying = null;
            final doing = context.read<VideoCubit>().state.doing;
            if (doing == Doing.playing) _goToSpoken();
          });
    return false;
  }

  Widget _line(int index) {
    final line = widget.lines[index];
    final isSpoken = index == _spoken;
    return _Line(
      line.text,
      key: isSpoken ? _spokenLine : null,
      isSpoken: isSpoken,
      onTap: () => context.read<VideoCubit>().seek(line.start),
    );
  }

  @override
  Widget build(BuildContext context) => BlocListener<VideoCubit, Playback>(
    listener: (_, playback) => _follow(playback.position),
    child: NotificationListener<UserScrollNotification>(
      onNotification: _onMoved,
      child: Scrollbar(
        controller: _scroll,
        child: CustomScrollView(
          controller: _scroll,
          center: _middle,
          slivers: [
            SliverList.builder(
              itemCount: _from,
              itemBuilder: (_, index) => _line(_from - 1 - index),
            ),
            SliverPadding(
              key: _middle,
              padding: const EdgeInsets.only(bottom: 16),
              sliver: SliverList.builder(
                itemCount: widget.lines.length - _from,
                itemBuilder: (_, index) => _line(_from + index),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(
    this.text, {
    required this.isSpoken,
    required this.onTap,
    super.key,
  });

  final String text;
  final bool isSpoken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isSpoken,
        child: ColoredBox(
          color: isSpoken ? colors.secondaryContainer : Colors.transparent,
          child: Pressable(
            onPress: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Align(
                  alignment: AlignmentDirectional.centerStart,
                  heightFactor: 1,
                  child: Text(
                    text,
                    // Tibetan, whatever the server calls the language.
                    style: textTheme.bodyLarge!.forNames.copyWith(
                      color: isSpoken
                          ? colors.onSecondaryContainer
                          : colors.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

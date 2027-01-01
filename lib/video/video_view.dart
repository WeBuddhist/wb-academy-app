import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/open_in_browser.dart';
import '../core/open_page.dart';
import '../core/parts/wait.dart';
import '../core/problem_card.dart';
import '../core/server/server_client.dart';
import '../core/settings/app_settings.dart';
import '../core/settings/preferences_cubit.dart';
import '../core/video_place.dart';
import '../core/web_pages.dart';
import '../course/course_cubit.dart';
import '../course/video_source.dart';
import 'file_cubit.dart';
import 'file_player.dart';
import 'file_repository.dart';
import 'full_screen.dart';
import 'playback.dart';
import 'playing_phone.dart';
import 'transcript_cubit.dart';
import 'transcript_languages.dart';
import 'transcript_repository.dart';
import 'transcript_view.dart';
import 'video_cubit.dart';
import 'youtube_cubit.dart';

/// Plays the video at [source], that of the lesson called [lessonId], from where the learner
/// stopped. It starts by itself.
class VideoView extends StatelessWidget {
  const VideoView(
    this.source, {
    required this.lessonId,
    required this.browserPage,
    super.key,
  });

  final String lessonId;
  final VideoSource source;

  /// Where the lesson is on the website, for if the video doesn't play here.
  final Uri? browserPage;

  @override
  Widget build(BuildContext context) {
    final course = context.read<CourseCubit>();
    final key = source.keyIn(lessonId);
    final start = course.state.answer?.videoPlaces[key]?.start ?? Duration.zero;
    void onStop(VideoPlace place) => course.keepVideoPlace(key, place);
    return MultiBlocProvider(
      providers: [
        BlocProvider<VideoCubit>(
          create: (_) => switch (source) {
            final YouTubeVideo video => YouTubeCubit(
              context.read<WebPages>(),
              video,
              appId: context.read<AppSettings>().appId,
              language: context.read<PreferencesCubit>().state.language.code,
              start: start,
              onStop: onStop,
              onLink: (address) {
                if (context.mounted) openPage(context, address);
              },
            ),
            final VideoFile video => FileCubit(
              video,
              files: FileRepository(context.read<ServerClient>()),
              phone: context.read<PlayingPhone>(),
              speed: context.read<PreferencesCubit>().state.videoSpeed,
              start: start,
              onStop: onStop,
            ),
          }..open(),
        ),
        BlocProvider(
          create: (_) => TranscriptCubit(
            TranscriptRepository(context.read<ServerClient>()),
            bestTranscriptsFirst(
              source.transcripts,
              context.read<PreferencesCubit>().state,
            ),
          )..open(),
        ),
      ],
      child: BlocConsumer<VideoCubit, Playback>(
        listenWhen: (before, after) => !before.isWatched && after.isWatched,
        listener: (_, _) => course.watched(lessonId),
        buildWhen: (_, _) => false,
        builder: (context, _) => FullScreen(
          child: _Arranged(
            _Player(source, browserPage: browserPage),
            isPlayable: context.select(
              (VideoCubit it) => it.state.problem == null,
            ),
            hasTranscript: context.select(
              (TranscriptCubit it) => it.state.all.isNotEmpty,
            ),
          ),
        ),
      ),
    );
  }
}

/// The [player] with the transcript below it or, where there is more width than
/// height, beside it.
class _Arranged extends StatelessWidget {
  const _Arranged(
    this.player, {
    required this.isPlayable,
    required this.hasTranscript,
  });

  /// The height that is enough for what is said if the video doesn't play.
  static const _message = 260.0;

  final Widget player;
  final bool isPlayable;
  final bool hasTranscript;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, space) {
      final isBeside = hasTranscript && space.maxWidth > space.maxHeight;
      final width = space.maxWidth * (isBeside ? 0.6 : 1);
      final highest = space.maxHeight * (hasTranscript && !isBeside ? 0.6 : 1);
      final asWide = width * 9 / 16;
      // The same parts either way, or the video would begin again when the
      // learner turns the phone.
      return Flex(
        direction: isBeside ? Axis.horizontal : Axis.vertical,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: width,
            height: min(highest, isPlayable ? asWide : max(asWide, _message)),
            child: player,
          ),
          if (hasTranscript) const Expanded(child: TranscriptView()),
        ],
      );
    },
  );
}

class _Player extends StatelessWidget {
  const _Player(this.source, {required this.browserPage});

  final VideoSource source;
  final Uri? browserPage;

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<VideoCubit>();
    final (doing, problem) = context.select(
      (VideoCubit it) => (it.state.doing, it.state.problem),
    );
    return Stack(
      fit: StackFit.expand,
      children: [
        switch (cubit) {
          YouTubeCubit(:final view) => WebViewWidget(controller: view),
          final FileCubit file => FilePlayer(file),
          _ => const SizedBox(),
        },
        if (problem != null)
          ColoredBox(
            color: Theme.of(context).colorScheme.surface,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  ProblemCard(
                    problem,
                    busy: false,
                    onTryAgain: () {
                      cubit.open();
                      // Without internet, it didn't come either.
                      context.read<TranscriptCubit>().open();
                    },
                  ),
                  // What its owner allows only on YouTube, the website can't
                  // play either.
                  if (switch (source) {
                        YouTubeVideo(:final page)
                            when problem == VideoProblem.notAllowed =>
                          page,
                        _ => browserPage,
                      }
                      case final page?)
                    OpenInBrowser(page),
                ],
              ),
            ),
          )
        // Nothing may lie over YouTube's player once it is there.
        else if (doing == Doing.opening)
          const ColoredBox(
            color: Colors.black,
            child: Center(child: Wait(size: 32, color: Colors.white)),
          ),
      ],
    );
  }
}

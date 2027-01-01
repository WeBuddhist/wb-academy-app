import 'dart:math';

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/brand.dart';
import '../core/motion.dart';
import '../core/parts/filled_page.dart';
import '../core/parts/next_page.dart';
import '../core/parts/pressable.dart';
import '../core/pictures/picture_or_logo.dart';
import '../core/server/answer_cubit.dart';
import '../core/theme.dart';
import '../core/video_place.dart';
import '../course/content_groups.dart';
import '../course/contents.dart';
import '../course/course_cubit.dart';
import '../course/course_standing.dart';
import '../course/video_picture.dart';
import '../l10n/texts.dart';
import '../video/video_view.dart';
import 'completed_mark.dart';
import 'lesson_buttons.dart';
import 'not_shown.dart';

/// One video of a course, and the way to the others. What is between them in the
/// course is left out.
class VideoScreen extends StatefulWidget {
  const VideoScreen._(this.first, {required this.from});

  /// Opens the video [first]. [cubit] is that of the course, which stays open below
  /// this page.
  static Route<void> route(
    CourseCubit cubit,
    Video first, {
    required String from,
  }) => MaterialPageRoute(
    builder: (_) => BlocProvider.value(
      value: cubit,
      child: VideoScreen._(first, from: from),
    ),
  );

  final Video first;

  /// The name of the page before.
  final String from;

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

class _VideoScreenState extends State<VideoScreen> {
  /// The id of the video that shows.
  late String _id = widget.first.id;

  /// Whether the learner went on from the video that they opened.
  bool _hasMoved = false;

  void _show(Video video) {
    setState(() {
      _id = video.id;
      _hasMoved = true;
    });
    announce(context, video.name);
  }

  @override
  Widget build(BuildContext context) {
    final standing = context
        .select<CourseCubit, AnswerState<CourseStanding>>((it) => it.state)
        .answer;
    final videos = standing?.contents.openVideos ?? const <Video>[];
    final at = videos.indexWhere((it) => it.id == _id);
    if (at < 0) {
      // Staff took it away meanwhile.
      return NextPage(
        from: widget.from,
        title: widget.first.name,
        slivers: (sides) => [
          NothingListed(
            Texts.of(context).courseErrorVideosUnavailable,
            sides: sides,
          ),
        ],
      );
    }
    final video = videos[at];
    VoidCallback? to(int index) => switch (videos.elementAtOrNull(index)) {
      final video? => () => _show(video),
      null => null,
    };
    return FilledPage(
      from: widget.from,
      title: video.name,
      isTitleLive: _hasMoved,
      mark: CompletedMark(of: video.id, isDone: video.isComplete),
      top: FilledPage.isLow(context)
          ? null
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (videos.length > 1)
                  _Pictures(
                    videos,
                    places: standing!.videoPlaces,
                    shown: at,
                    onShow: _show,
                  ),
                _Where(video.place),
              ],
            ),
      body: switch (video.onYouTube) {
        final onYouTube? => VideoView(
          onYouTube,
          key: ValueKey(video.id),
          lessonId: video.id,
          browserPage: video.browserPage,
        ),
        null => NotShown(video.browserPage),
      },
      bottom: LessonButtons(
        onPrevious: at > 0 ? to(at - 1) : null,
        onNext: to(at + 1),
      ),
    );
  }
}

/// Where in the course the video is.
class _Where extends StatelessWidget {
  const _Where(this.place);

  final Place place;

  @override
  Widget build(BuildContext context) {
    final ThemeData(colorScheme: colors, :textTheme) = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Text(
        '${place.section.name} / ${place.subsection.name}',
        style: textTheme.bodyMedium!.forNames.copyWith(
          color: colors.onSurfaceVariant,
        ),
      ),
    );
  }
}

/// Small pictures of all the videos, which lead to them.
class _Pictures extends StatefulWidget {
  const _Pictures(
    this.videos, {
    required this.places,
    required this.shown,
    required this.onShow,
  });

  final List<Video> videos;
  final Map<VideoKey, VideoPlace> places;

  /// Which one the learner sees now.
  final int shown;
  final ValueChanged<Video> onShow;

  @override
  State<_Pictures> createState() => _PicturesState();
}

class _PicturesState extends State<_Pictures> {
  static const _side = 16.0;
  static const _width = 128.0;
  static const _space = 8.0;

  late final _scroll = ScrollController(initialScrollOffset: _offset);

  /// Puts the one that shows at the start, with the end of the one before.
  double get _offset => max(0, widget.shown * (_width + _space) - _side);

  @override
  void didUpdateWidget(_Pictures before) {
    super.didUpdateWidget(before);
    if (widget.shown == before.shown) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final offset = min(_offset, _scroll.position.maxScrollExtent);
      if (prefersStillness(context)) {
        _scroll.jumpTo(offset);
      } else {
        _scroll.animateTo(offset, duration: gentle, curve: Curves.easeOutCubic);
      }
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizedBox(
    height: _width / PictureOrLogo.shape + 2 * _Picture.edge,
    child: ListView.separated(
      controller: _scroll,
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: _side),
      itemCount: widget.videos.length,
      separatorBuilder: (_, _) => const SizedBox(width: _space),
      itemBuilder: (_, index) {
        final video = widget.videos[index];
        return SizedBox(
          width: _width,
          child: _Picture(
            video,
            place: widget.places[video.key],
            isShown: index == widget.shown,
            onTap: () => widget.onShow(video),
          ),
        );
      },
    ),
  );
}

class _Picture extends StatelessWidget {
  const _Picture(
    this.video, {
    required this.place,
    required this.isShown,
    required this.onTap,
  });

  /// The width of the frame around the one that shows.
  static const edge = 3.0;

  final Video video;
  final VideoPlace? place;
  final bool isShown;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final Video(:name, :isComplete) = video;
    return MergeSemantics(
      child: Semantics(
        button: true,
        selected: isShown,
        label: switch (video.percentWatched(place)) {
          _ when isComplete => texts.courseAccessibilityVideoThumbnailCompleted(
            name,
          ),
          0 => texts.courseAccessibilityVideoThumbnailNotStarted(name),
          final percent => texts.courseAccessibilityVideoThumbnailInProgress(
            name,
            percent,
          ),
        },
        child: Pressable(
          onPress: isShown ? null : onTap,
          corners: Brand.controlCorners,
          child: Container(
            padding: const EdgeInsets.all(edge),
            decoration: isShown
                ? ShapeDecoration(
                    shape: RoundedSuperellipseBorder(
                      borderRadius: BorderRadius.all(
                        Brand.controlCorners.topLeft +
                            const Radius.circular(edge),
                      ),
                      side: BorderSide(
                        color: Theme.of(context).colorScheme.secondary,
                        width: edge,
                      ),
                    ),
                  )
                : null,
            child: VideoPicture(video, place: place),
          ),
        ),
      ),
    );
  }
}

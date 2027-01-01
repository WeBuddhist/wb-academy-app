import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/parts/app_icon.dart';
import '../core/pictures/picture_or_logo.dart';
import '../core/progress.dart';
import '../core/progress_bar.dart';
import '../core/video_place.dart';
import 'contents.dart';
import 'video_source.dart';

/// A small picture of a [video], or only the sign for one. A line along its lower edge shows how far the
/// learner watched it, and a mark whether it is completed or still locked.
///
/// A screen reader needs words for all that elsewhere.
class VideoPicture extends StatelessWidget {
  const VideoPicture(this.video, {required this.place, super.key});

  final Video video;

  /// Where the learner is in it. Null if they haven't begun.
  final VideoPlace? place;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final watched = video.percentWatched(place);
    final mark = switch (video) {
      _ when video.place.subsection.isLocked => AppIcon.locked,
      Video(isComplete: true) => AppIcon.done,
      _ => null,
    };
    Widget badge(Color color, AppIcon icon, Color foreground) => Container(
      margin: const EdgeInsets.all(4),
      padding: const EdgeInsets.all(2),
      decoration: ShapeDecoration(shape: const CircleBorder(), color: color),
      child: Icon(icon.of(context), size: 16, color: foreground),
    );
    return ExcludeSemantics(
      child: ClipRSuperellipse(
        borderRadius: Brand.controlCorners,
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (video.source case YouTubeVideo(:final picture)) ...[
              PictureOrLogo(picture),
              badge(Colors.black54, AppIcon.goOn, Colors.white),
            ] else
              // The server has none of our own, and they are too large to take
              // one out on the phone.
              AspectRatio(
                aspectRatio: PictureOrLogo.shape,
                child: ColoredBox(
                  color: colors.surfaceDim,
                  child: Icon(
                    AppIcon.video.of(context),
                    size: 32,
                    color: colors.onSurfaceVariant,
                  ),
                ),
              ),
            if (mark != null)
              PositionedDirectional(
                top: 0,
                end: 0,
                child: badge(colors.surface, mark, colors.secondary),
              ),
            if (watched > 0)
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ProgressBar.onEdge(Progress(done: watched, total: 100)),
              ),
          ],
        ),
      ),
    );
  }
}

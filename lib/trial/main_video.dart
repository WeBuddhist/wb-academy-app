import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../core/settings/app_settings.dart';
import 'course_video_player.dart';
import 'trial_app.dart';
import 'youtube_player.dart';

/// Starts the video trial instead of the app:
///
///     flutter run --flavor staging -t lib/trial/main_video.dart
Future<void> main() async {
  const localServer = String.fromEnvironment('LOCAL_SERVER');
  WidgetsFlutterBinding.ensureInitialized();
  startVideoTrial(
    AppSettings.forVersion(appFlavor, localServer: localServer),
    newPlayer: (source) => source.isYouTube
        // Local and staging have the same ID on both platforms.
        ? YouTubePlayer(appId: 'org.webuddhist.academy.$appFlavor')
        : CourseVideoPlayer(),
    folder: await getApplicationSupportDirectory(),
  );
}

import 'dart:io';

import '../core/settings/app_settings.dart';
import 'trial_server.dart';
import 'web_session.dart';

/// What the screens of the trial share.
class Trial {
  Trial(AppSettings settings) : server = TrialServer(settings) {
    session = WebSession(server);
  }

  final TrialServer server;
  late final WebSession session;

  /// Whether our native part adds the page script before the page's own. Turn
  /// it off to add it later, the only way Flutter's own web view offers.
  bool addsScriptEarly = true;

  String webView = 'not opened yet';

  /// One for each time a lesson was opened, in order.
  final _results = <LessonResult>[];

  LessonResult newResult(Lesson lesson) {
    final result = LessonResult(lesson);
    _results.add(result);
    return result;
  }

  /// How [lesson] did the last time it was opened.
  String summaryOf(Lesson lesson) =>
      _results.where((it) => it.lesson.id == lesson.id).lastOrNull?.summary ??
      (lesson.isComplete ? LessonResult.alreadyComplete : 'Not tried');

  /// The results as text, with nothing in it about who the learner is.
  String report() => [
    'Lesson trial on ${Platform.operatingSystem} '
        '${Platform.operatingSystemVersion}',
    'Web view: $webView',
    for (final result in _results) ...[
      '',
      '${result.lesson.group}, ${result.lesson.title}: ${result.summary}',
      ...result.events,
    ],
  ].join('\n');
}

/// What happened when a lesson was opened.
class LessonResult {
  LessonResult(this.lesson);

  static const alreadyComplete = 'Was already complete';

  final Lesson lesson;

  /// What the page and the app did, in order.
  final events = <String>[];

  bool isComplete = false;

  /// Whether the server has the lesson as complete too. Null while unknown.
  bool? serverAgrees;

  String get summary {
    if (isComplete) {
      return switch (serverAgrees) {
        null => 'Completed once.',
        true => 'Completed once. The server agrees.',
        false => 'Completed once, but not on the server.',
      };
    }
    // Most completed lessons don't report themselves again.
    return lesson.isComplete ? alreadyComplete : 'Opened, not complete';
  }
}

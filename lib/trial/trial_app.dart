import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/server/https_only.dart';
import '../core/settings/app_settings.dart';
import 'course_player.dart';
import 'lessons_screen.dart';
import 'sign_in_screen.dart';
import 'trial.dart';
import 'trial_server.dart';
import 'video.dart';
import 'video_trial.dart';
import 'videos_screen.dart';

/// Trial A: do real lessons work in a web view, and can we tell when they are
/// complete?
///
/// This is a throwaway app. docs/trials/lessons.md says how to use it, what it
/// found, and everything to delete once the answers are in.
void startLessonTrial(AppSettings settings) {
  final trial = Trial(settings);
  _start(
    'Lesson trial',
    trial.server,
    (course) => LessonsScreen(trial: trial, course: course),
  );
}

/// Trial B: do course videos play the way learners need?
///
/// Also a throwaway app, described in docs/trials/video.md.
void startVideoTrial(
  AppSettings settings, {
  required CoursePlayer Function(VideoSource) newPlayer,
  required Directory folder,
}) {
  final trial = VideoTrial(
    TrialServer(settings),
    newPlayer: newPlayer,
    folder: folder,
  );
  _start(
    'Video trial',
    trial.server,
    (course) => VideosScreen(trial: trial, course: course),
  );
}

void _start(
  String title,
  TrialServer server,
  Widget Function(Course) openCourse,
) {
  if (server.settings.clientId == null) {
    throw ArgumentError('Run the trial with --flavor staging or local');
  }
  HttpsOnly.enforce(server.settings);
  runApp(
    _TrialApp(
      title: title,
      home: SignInScreen(title: title, server: server, openCourse: openCourse),
    ),
  );
}

class _TrialApp extends StatelessWidget {
  const _TrialApp({required this.title, required this.home});

  final String title;
  final Widget home;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFC8044),
        brightness: brightness,
      ),
    );
    return MaterialApp(
      title: title,
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: home,
    );
  }
}

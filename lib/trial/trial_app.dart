import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../core/server/https_only.dart';
import '../core/settings/app_settings.dart';
import 'sign_in_screen.dart';
import 'trial.dart';

/// Trial A: do real lessons work in a web view, and can we tell when they are
/// complete?
///
/// This is a throwaway app. docs/trials/lessons.md says how to use it, what it
/// found, and everything to delete once the answers are in.
void startLessonTrial(AppSettings settings) {
  if (settings.clientId == null) {
    throw ArgumentError('Run the trial with --flavor staging or local');
  }
  if (!settings.allowsHttp) {
    HttpOverrides.global = HttpsOnly(HttpOverrides.current);
  }
  runApp(_TrialApp(Trial(settings)));
}

class _TrialApp extends StatelessWidget {
  const _TrialApp(this.trial);

  final Trial trial;

  @override
  Widget build(BuildContext context) {
    ThemeData theme(Brightness brightness) => ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xFFFC8044),
        brightness: brightness,
      ),
    );
    return MaterialApp(
      title: 'Lesson trial',
      debugShowCheckedModeBanner: false,
      theme: theme(Brightness.light),
      darkTheme: theme(Brightness.dark),
      home: SignInScreen(trial: trial),
    );
  }
}

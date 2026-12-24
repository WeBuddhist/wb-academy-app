import 'dart:io';

import 'package:material_ui/material_ui.dart';

import 'core/server/https_only.dart';
import 'core/settings/app_settings.dart';
import 'start/start_screen.dart';

void startApp(AppSettings settings) {
  if (!settings.allowsHttp) {
    HttpOverrides.global = HttpsOnly(HttpOverrides.current);
  }
  runApp(WbAcademyApp(settings: settings));
}

class WbAcademyApp extends StatelessWidget {
  const WbAcademyApp({required this.settings, super.key});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: settings.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFC8044)),
      ),
      home: StartScreen(settings: settings),
    );
  }
}

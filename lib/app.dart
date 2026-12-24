import 'package:material_ui/material_ui.dart';

import 'core/settings/app_settings.dart';
import 'start/start_screen.dart';

class WbAcademyApp extends StatelessWidget {
  const WbAcademyApp({
    required this.settings,
    required this.checkServer,
    super.key,
  });

  final AppSettings settings;
  final Future<bool> Function(Uri server) checkServer;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: settings.appName,
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFFC8044)),
      ),
      home: StartScreen(settings: settings, checkServer: checkServer),
    );
  }
}

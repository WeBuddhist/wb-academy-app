import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/auth_cubit.dart';
import 'auth/auth_repository.dart';
import 'auth/sign_in_screen.dart';
import 'auth/welcome_screen.dart';
import 'core/server/https_only.dart';
import 'core/server/server_client.dart';
import 'core/settings/app_settings.dart';
import 'core/theme.dart';
import 'learn/home_screen.dart';

void startApp(AppSettings settings) {
  HttpsOnly.enforce(settings);
  final auth = AuthRepository(ServerClient(settings));
  runApp(
    BlocProvider(
      create: (_) => AuthCubit(auth)..open(),
      child: WbAcademyApp(settings: settings),
    ),
  );
}

class WbAcademyApp extends StatefulWidget {
  const WbAcademyApp({required this.settings, super.key});

  final AppSettings settings;

  @override
  State<WbAcademyApp> createState() => _WbAcademyAppState();
}

class _WbAcademyAppState extends State<WbAcademyApp> {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: _navigator,
      title: widget.settings.appName,
      debugShowCheckedModeBanner: false,
      theme: appTheme,
      home: BlocConsumer<AuthCubit, AuthState>(
        listener: (_, state) {
          final navigator = _navigator.currentState!;
          // Whoever signs in or out leaves the screens of before.
          navigator.popUntil((route) => route.isFirst);
          if (state is SignedOut && state.ended) {
            navigator.push(SignInScreen.route(signInEnded: true));
          }
        },
        builder: (_, state) => switch (state) {
          AuthOpening() => const Scaffold(),
          SignedOut() => WelcomeScreen(settings: widget.settings),
          SignedIn(:final learner) => HomeScreen(learner: learner),
        },
      ),
    );
  }
}

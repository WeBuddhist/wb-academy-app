import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import 'auth/account_repository.dart';
import 'auth/auth_cubit.dart';
import 'auth/auth_repository.dart';
import 'auth/phone_accounts.dart';
import 'auth/sign_in_screen.dart';
import 'auth/welcome_screen.dart';
import 'core/learner_store.dart';
import 'core/licences.dart';
import 'core/pictures/picture_store.dart';
import 'core/server/https_only.dart';
import 'core/server/server_client.dart';
import 'core/settings/app_language.dart';
import 'core/settings/app_settings.dart';
import 'core/settings/preferences_cubit.dart';
import 'core/theme.dart';
import 'core/tibetan_dates.dart';
import 'core/web_pages.dart';
import 'course/late_completions.dart';
import 'home/home_screen.dart';
import 'l10n/texts.dart';
import 'learn/learn_cubit.dart';
import 'learn/learn_repository.dart';
import 'video/playing_phone.dart';

Future<void> startApp(AppSettings settings) async {
  WidgetsFlutterBinding.ensureInitialized();
  HttpsOnly.enforce(settings);
  addTibetanDates();
  addLicences();
  final preferences = await PreferencesCubit.open();
  final pictures = PictureStore();
  final pages = WebPages();
  final learnerStore = LearnerStore();
  final server = ServerClient(
    settings,
    learnerStore: learnerStore,
    pictures: pictures,
    pages: pages,
    language: () => preferences.state.language.code,
  );
  runApp(
    MultiBlocProvider(
      providers: [
        RepositoryProvider.value(value: settings),
        RepositoryProvider.value(value: server),
        RepositoryProvider.value(value: learnerStore),
        RepositoryProvider.value(value: pictures),
        RepositoryProvider.value(value: pages),
        RepositoryProvider(create: (_) => LateCompletions()),
        RepositoryProvider(create: (_) => PlayingPhone()),
        RepositoryProvider(create: (_) => AccountRepository(server)),
        RepositoryProvider(
          create: (_) => PhoneAccounts(
            settings,
            language: () => preferences.state.language,
          ),
        ),
        BlocProvider(create: (_) => preferences),
        BlocProvider(create: (_) => AuthCubit(AuthRepository(server))..open()),
      ],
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

class _WbAcademyAppState extends State<WbAcademyApp>
    with WidgetsBindingObserver {
  final _navigator = GlobalKey<NavigatorState>();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // The phone's language changed, and the app may be following it.
  @override
  void didChangeLocales(List<Locale>? locales) => setState(() {});

  @override
  Widget build(BuildContext context) {
    final preferences = context.watch<PreferencesCubit>().state;
    return MaterialApp(
      navigatorKey: _navigator,
      title: widget.settings.appName,
      debugShowCheckedModeBanner: false,
      locale: preferences.language.locale,
      supportedLocales: [
        for (final language in AppLanguage.available) language.locale,
      ],
      localizationsDelegates: Texts.localizationsDelegates,
      theme: appTheme(Brightness.light, preferences.language),
      darkTheme: appTheme(Brightness.dark, preferences.language),
      themeMode: preferences.theme,
      builder: (context, child) => AnnotatedRegion(
        // The clock and battery at the top of the phone's screen.
        value: Theme.of(context).brightness == Brightness.light
            ? SystemUiOverlayStyle.dark
            : SystemUiOverlayStyle.light,
        child: child!,
      ),
      home: BlocConsumer<AuthCubit, AuthState>(
        listener: (_, state) {
          final navigator = _navigator.currentState!;
          // Whoever signs in or out leaves the screens of before.
          navigator.popUntil((route) => route.isFirst);
          if (state is SignedOut && state.ended) {
            navigator.push(
              SignInScreen.route(reason: SignInReason.signInEnded),
            );
          }
        },
        builder: (_, state) => switch (state) {
          AuthOpening() => const Scaffold(),
          SignedOut() => const WelcomeScreen(),
          SignedIn(:final learner) => RepositoryProvider(
            create: (context) => LearnRepository(
              context.read<ServerClient>(),
              username: learner.username,
            ),
            child: BlocProvider(
              create: (context) => LearnCubit(
                context.read<LearnRepository>(),
                context.read<LateCompletions>(),
              )..open(),
              child: HomeScreen(learner: learner),
            ),
          ),
        },
      ),
    );
  }
}

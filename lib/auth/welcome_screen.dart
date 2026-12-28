import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/settings/app_settings.dart';
import '../core/settings/choose_language.dart';
import '../core/settings/preferences_cubit.dart';
import '../l10n/texts.dart';
import 'server_status.dart';
import 'sign_in_screen.dart';
import 'welcome_backdrop.dart';

/// The first screen for someone who isn't signed in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final texts = Texts.of(context);
    final language = context.watch<PreferencesCubit>().state.language;
    return Scaffold(
      body: WelcomeBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: MergeSemantics(
                    child: Semantics(
                      label: texts.profileSettingsLanguageTitle,
                      child: TextButton.icon(
                        onPressed: () => chooseLanguage(context),
                        icon: const Icon(Icons.language),
                        label: languageName(context, language),
                      ),
                    ),
                  ),
                ),
              ),
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                            children: [
                              Image.asset(
                                'assets/images/logo.png',
                                height: 64,
                                excludeFromSemantics: true,
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  settings.appName,
                                  style: text.titleMedium,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 32),
                          Text(
                            texts.authorizationStartupInfoMessage,
                            style: text.headlineLarge,
                          ),
                          const SizedBox(height: 32),
                          FilledButton(
                            onPressed: () =>
                                Navigator.of(context)
                                    .push(SignInScreen.route()),
                            child: Text(texts.coreSignInLogInBtn),
                          ),
                          if (settings.showsServer) ...[
                            const SizedBox(height: 24),
                            ServerStatus(server: settings.server),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

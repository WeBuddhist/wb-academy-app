import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../core/parts/heading.dart';
import '../core/settings/app_settings.dart';
import '../core/settings/choose_language.dart';
import '../core/settings/preferences_cubit.dart';
import '../l10n/texts.dart';
import 'server_status.dart';
import 'sign_in_screen.dart';
import 'sign_up_screen.dart';
import 'signed_out_page.dart';

/// The first screen for someone who isn't signed in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final texts = Texts.of(context);
    final settings = context.read<AppSettings>();
    final language = context.watch<PreferencesCubit>().state.language;
    return SignedOutPage(
      top: Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: MergeSemantics(
            child: Semantics(
              label: texts.profileSettingsLanguageTitle,
              child: LinkButton(
                onPressed: () => chooseLanguage(context),
                icon: AppIcon.language,
                child: languageName(context, language),
              ),
            ),
          ),
        ),
      ),
      bottom: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 32),
          MainButton(
            onPressed: () => Navigator.of(context).push(SignInScreen.route()),
            child: Text(texts.coreSignInLogInBtn),
          ),
          const SizedBox(height: 12),
          OtherButton(
            onPressed: () => Navigator.of(context).push(SignUpScreen.route()),
            child: Text(texts.authorizationSignUpCreateAccountBtn),
          ),
          if (settings.showsServer) ...[
            const SizedBox(height: 24),
            ServerStatus(server: settings.server),
          ],
        ],
      ),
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
              Expanded(child: Text(settings.appName, style: text.titleMedium)),
            ],
          ),
          const SizedBox(height: 32),
          Heading(
            child: Text(
              texts.authorizationStartupInfoMessage,
              style: text.headlineLarge,
            ),
          ),
        ],
      ),
    );
  }
}

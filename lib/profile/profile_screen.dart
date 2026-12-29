import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../auth/auth_repository.dart';
import '../core/settings/choose_language.dart';
import '../core/settings/choose_theme.dart';
import '../core/settings/preferences_cubit.dart';
import '../l10n/texts.dart';

/// The Profile tab. For now it only says who is signed in and holds the
/// settings, which move to their own page in step 6 of the plan.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({required this.learner, super.key});

  final Learner learner;

  Future<void> _logOut(BuildContext context) async {
    final auth = context.read<AuthCubit>();
    final texts = Texts.of(context);
    final sure = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(texts.profileLogoutAlertTitle),
        content: Text(texts.profileLogoutAlertText),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(texts.coreAlertCancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(texts.coreAlertLogout),
          ),
        ],
      ),
    );
    if (sure ?? false) await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final preferences = context.watch<PreferencesCubit>().state;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                children: [
                  Text(
                    learner.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  ListTile(
                    leading: const Icon(Icons.language),
                    title: Text(texts.profileSettingsLanguageTitle),
                    subtitle: languageName(context, preferences.language),
                    onTap: () => chooseLanguage(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.contrast),
                    title: Text(texts.profileSettingsThemeTitle),
                    subtitle: Text(themeName(preferences.theme, texts)),
                    onTap: () => chooseTheme(context),
                  ),
                  ListTile(
                    leading: const Icon(Icons.info_outline),
                    title: Text(
                      MaterialLocalizations.of(context).licensesPageTitle,
                    ),
                    onTap: () => showLicensePage(context: context),
                  ),
                  const SizedBox(height: 24),
                  TextButton(
                    onPressed: () => _logOut(context),
                    child: Text(texts.coreAlertLogout),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

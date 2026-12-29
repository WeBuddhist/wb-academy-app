import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../auth/auth_repository.dart';
import '../core/settings/choose_language.dart';
import '../core/settings/choose_theme.dart';
import '../core/settings/preferences_cubit.dart';
import '../core/tab_page.dart';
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
    final colors = Theme.of(context).colorScheme;
    final preferences = context.watch<PreferencesCubit>().state;
    return TabPage(
      title: texts.coreMainscreenProfile,
      slivers: (sides) => [
        SliverPadding(
          padding: sides.copyWith(top: 24),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                Row(
                  spacing: 16,
                  children: [
                    CircleAvatar(
                      radius: 28,
                      backgroundColor: colors.surfaceDim,
                      foregroundColor: colors.onSurfaceVariant,
                      child: const Icon(Icons.person, size: 32),
                    ),
                    Expanded(
                      child: Text(
                        learner.name,
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Card(
                  child: Column(
                    children: [
                      ListTile(
                        leading: const Icon(Icons.language),
                        title: Text(texts.profileSettingsLanguageTitle),
                        subtitle: languageName(context, preferences.language),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => chooseLanguage(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.contrast),
                        title: Text(texts.profileSettingsThemeTitle),
                        subtitle: Text(themeName(preferences.theme, texts)),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => chooseTheme(context),
                      ),
                      const Divider(height: 1),
                      ListTile(
                        leading: const Icon(Icons.info_outline),
                        title: Text(
                          MaterialLocalizations.of(context).licensesPageTitle,
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => showLicensePage(context: context),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Card(
                  child: ListTile(
                    leading: const Icon(Icons.logout),
                    title: Text(texts.coreAlertLogout),
                    onTap: () => _logOut(context),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

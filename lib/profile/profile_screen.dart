import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../auth/auth_repository.dart';
import '../core/brand.dart';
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
    final preferences = context.watch<PreferencesCubit>().state;
    return TabPage(
      title: texts.coreMainscreenProfile,
      slivers: (sides) => [
        SliverPadding(
          padding: sides.copyWith(top: 16),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                _Who(learner),
                const SizedBox(height: 16),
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

/// Who is signed in, below a banner. Both are as on the website's profile page.
class _Who extends StatelessWidget {
  const _Who(this.learner);

  static const _bannerHeight = 104.0;
  static const _pictureSize = 88.0;

  final Learner learner;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    return Card(
      child: Stack(
        children: [
          const SizedBox(
            height: _bannerHeight,
            width: double.infinity,
            child: _Banner(),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              16,
              _bannerHeight - _pictureSize / 2,
              16,
              16,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 8,
              children: [
                Align(
                  alignment: AlignmentDirectional.centerStart,
                  child: Container(
                    width: _pictureSize,
                    height: _pictureSize,
                    decoration: BoxDecoration(
                      color: colors.surfaceDim,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: colors.surfaceContainer,
                        width: 4,
                      ),
                    ),
                    child: Icon(
                      Icons.person,
                      size: 48,
                      color: colors.onSurfaceVariant,
                    ),
                  ),
                ),
                Text(learner.name, style: theme.textTheme.titleLarge),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sand with a large, faint logo.
class _Banner extends StatelessWidget {
  const _Banner();

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: LinearGradient(
        colors: switch (Theme.of(context).brightness) {
          Brightness.light => const [Brand.parchment, Brand.sand, Brand.dusk],
          Brightness.dark => const [Brand.cocoa, Brand.deepBrown],
        },
      ),
    ),
    child: const Stack(
      clipBehavior: Clip.hardEdge,
      children: [
        PositionedDirectional(
          end: -32,
          top: -24,
          width: 200,
          child: Opacity(
            opacity: 0.22,
            child: Image(
              image: AssetImage('assets/images/logo.png'),
              excludeFromSemantics: true,
            ),
          ),
        ),
      ],
    ),
  );
}

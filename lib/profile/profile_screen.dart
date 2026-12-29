import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../auth/auth_cubit.dart';
import '../auth/auth_repository.dart';
import '../core/brand.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/ask.dart';
import '../core/parts/licences_page.dart';
import '../core/parts/row_group.dart';
import '../core/parts/tab_page.dart';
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
    final sure = await ask(
      context,
      title: texts.profileLogoutAlertTitle,
      question: texts.profileLogoutAlertText,
      yes: texts.coreAlertLogout,
    );
    if (sure) await auth.signOut();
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
                RowGroup(
                  rows: [
                    GroupRow(
                      icon: AppIcon.language,
                      title: texts.profileSettingsLanguageTitle,
                      value: languageName(context, preferences.language),
                      onTap: () => chooseLanguage(context),
                    ),
                    GroupRow(
                      icon: AppIcon.theme,
                      title: texts.profileSettingsThemeTitle,
                      value: Text(themeName(preferences.theme, texts)),
                      onTap: () => chooseTheme(context),
                    ),
                    GroupRow(
                      icon: AppIcon.about,
                      title: MaterialLocalizations.of(context)
                          .licensesPageTitle,
                      onTap: () => showLicences(
                        context,
                        from: texts.coreMainscreenProfile,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                RowGroup(
                  rows: [
                    GroupRow(
                      icon: AppIcon.logOut,
                      title: texts.coreAlertLogout,
                      leadsOn: false,
                      risky: true,
                      onTap: () => _logOut(context),
                    ),
                  ],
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
                      AppIcon.profileOpen.of(context),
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

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../parts/choose.dart';
import 'preferences_cubit.dart';

/// Lets someone choose light or dark colours, which change at once.
Future<void> chooseTheme(BuildContext context) async {
  final preferences = context.read<PreferencesCubit>();
  final texts = Texts.of(context);
  final chosen = await choose(
    context,
    title: texts.profileSettingsThemeTitle,
    options: {
      for (final theme in ThemeMode.values)
        theme: Text(themeName(theme, texts)),
    },
    current: preferences.state.theme,
  );
  if (chosen != null) preferences.chooseTheme(chosen);
}

String themeName(ThemeMode theme, Texts texts) => switch (theme) {
  ThemeMode.system => texts.profileSettingsThemeSystem,
  ThemeMode.light => texts.profileSettingsThemeLight,
  ThemeMode.dark => texts.profileSettingsThemeDark,
};

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../l10n/texts.dart';
import '../parts/choose.dart';
import '../theme.dart';
import 'app_language.dart';
import 'preferences_cubit.dart';

/// Lets someone choose the app's language, which changes at once.
Future<void> chooseLanguage(BuildContext context) async {
  final preferences = context.read<PreferencesCubit>();
  final chosen = await choose(
    context,
    title: Texts.of(context).profileSettingsLanguageTitle,
    options: {
      for (final language in AppLanguage.available)
        language: languageName(context, language),
    },
    current: preferences.state.language,
  );
  if (chosen != null) preferences.chooseLanguage(chosen);
}

/// The name of [language], in the font of that language.
Text languageName(BuildContext context, AppLanguage language) {
  final phone = Typography.material2021(platform: Theme.of(context).platform);
  return Text(
    language.label,
    locale: language.locale,
    style: TextStyle(
      fontFamily: ordinaryFont(language) ?? phone.black.bodyLarge?.fontFamily,
    ),
  );
}

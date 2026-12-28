import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';

class Preferences {
  const Preferences({this.chosenLanguage, this.theme = ThemeMode.system});

  /// Null until someone chooses: the app then follows the phone.
  final AppLanguage? chosenLanguage;

  final ThemeMode theme;

  AppLanguage get language => chosenLanguage ?? AppLanguage.ofPhone;
}

/// What people choose about how the app looks, signed in or not.
class PreferencesCubit extends Cubit<Preferences> {
  PreferencesCubit._(this._storage, super.initialState);

  static const _language = 'language';
  static const _theme = 'theme';

  final SharedPreferencesAsync _storage;

  /// Reads what was chosen when the app was last open.
  static Future<PreferencesCubit> open() async {
    final storage = SharedPreferencesAsync();
    String? language;
    String? theme;
    try {
      language = await storage.getString(_language);
      theme = await storage.getString(_theme);
    } on PlatformException {
      // The app then opens as if nothing was chosen.
    }
    return PreferencesCubit._(
      storage,
      Preferences(
        chosenLanguage: AppLanguage.available
            .where((available) => available.code == language)
            .firstOrNull,
        theme: ThemeMode.values.asNameMap()[theme] ?? ThemeMode.system,
      ),
    );
  }

  void chooseLanguage(AppLanguage language) {
    emit(Preferences(chosenLanguage: language, theme: state.theme));
    unawaited(_keep(_language, language.code));
  }

  void chooseTheme(ThemeMode theme) {
    emit(Preferences(chosenLanguage: state.chosenLanguage, theme: theme));
    unawaited(_keep(_theme, theme.name));
  }

  Future<void> _keep(String name, String value) async {
    try {
      await _storage.setString(name, value);
    } on PlatformException {
      // It then lasts until the app closes.
    }
  }
}

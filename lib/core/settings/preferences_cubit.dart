import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_language.dart';

class Preferences {
  const Preferences({
    this.chosenLanguage,
    this.theme = ThemeMode.system,
    this.transcriptLanguage,
    this.videoSpeed = 1,
  });

  /// Null until someone chooses: the app then follows the phone.
  final AppLanguage? chosenLanguage;

  final ThemeMode theme;

  /// The language that someone chose for the transcripts of videos, as the server
  /// calls it. Null until they choose.
  final String? transcriptLanguage;

  /// How many times faster than usual our own videos play.
  final double videoSpeed;

  AppLanguage get language => chosenLanguage ?? AppLanguage.ofPhone;

  Preferences _with({
    AppLanguage? chosenLanguage,
    ThemeMode? theme,
    String? transcriptLanguage,
    double? videoSpeed,
  }) => Preferences(
    chosenLanguage: chosenLanguage ?? this.chosenLanguage,
    theme: theme ?? this.theme,
    transcriptLanguage: transcriptLanguage ?? this.transcriptLanguage,
    videoSpeed: videoSpeed ?? this.videoSpeed,
  );
}

/// What people choose for the whole app, signed in or not.
class PreferencesCubit extends Cubit<Preferences> {
  PreferencesCubit._(this._storage, super.initialState);

  static const _language = 'language';
  static const _theme = 'theme';
  static const _transcript = 'transcript language';
  static const _speed = 'video speed';

  final SharedPreferencesAsync _storage;

  /// Reads what was chosen when the app was last open.
  static Future<PreferencesCubit> open() async {
    final storage = SharedPreferencesAsync();
    String? language;
    String? theme;
    String? transcript;
    String? speed;
    try {
      language = await storage.getString(_language);
      theme = await storage.getString(_theme);
      transcript = await storage.getString(_transcript);
      speed = await storage.getString(_speed);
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
        transcriptLanguage: transcript,
        videoSpeed: double.tryParse(speed ?? '') ?? 1,
      ),
    );
  }

  void chooseLanguage(AppLanguage language) {
    emit(state._with(chosenLanguage: language));
    unawaited(_keep(_language, language.code));
  }

  void chooseTheme(ThemeMode theme) {
    emit(state._with(theme: theme));
    unawaited(_keep(_theme, theme.name));
  }

  void chooseTranscriptLanguage(String language) {
    emit(state._with(transcriptLanguage: language));
    unawaited(_keep(_transcript, language));
  }

  void chooseVideoSpeed(double speed) {
    emit(state._with(videoSpeed: speed));
    unawaited(_keep(_speed, '$speed'));
  }

  Future<void> _keep(String name, String value) async {
    try {
      await _storage.setString(name, value);
    } on PlatformException {
      // It then lasts until the app closes.
    }
  }
}

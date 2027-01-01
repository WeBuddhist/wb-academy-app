import 'package:flutter_bloc/flutter_bloc.dart';

import 'transcript.dart';
import 'transcript_repository.dart';

class TranscriptState {
  const TranscriptState({this.all = const {}, this.language});

  /// The transcripts that there are, by the server's name for their language.
  final Map<String, List<TranscriptLine>> all;

  /// That of the one that shows. Null if there is none, or not yet.
  final String? language;

  List<TranscriptLine> get lines => all[language] ?? const [];
}

/// Gets the transcripts of a video.
class TranscriptCubit extends Cubit<TranscriptState> {
  /// The one of [_addresses] that suits the learner best comes first.
  TranscriptCubit(this._transcripts, this._addresses)
    : super(const TranscriptState());

  final TranscriptRepository _transcripts;
  final Map<String, Uri> _addresses;

  /// Gets all of them, because the server promises some that it doesn't have.
  /// Shows the first as soon as it can't be another one. Again, it gets those that
  /// didn't come before.
  Future<void> open() async {
    final asked = {
      for (final MapEntry(key: language, value: address) in _addresses.entries)
        if (!state.all.containsKey(language))
          language: _transcripts.at(address),
    };
    for (final MapEntry(key: language, value: asked) in asked.entries) {
      final lines = await asked;
      if (isClosed) return;
      if (lines.isEmpty) continue;
      emit(
        TranscriptState(
          all: {...state.all, language: lines},
          language: state.language ?? language,
        ),
      );
    }
  }

  void choose(String language) =>
      emit(TranscriptState(all: state.all, language: language));
}

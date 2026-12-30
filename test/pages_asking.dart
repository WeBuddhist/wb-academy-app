import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:wb_academy/core/server/answer_cubit.dart';

/// Knows which pages of the app are still finding out what to show, so that a
/// test can wait for exactly that, however slow the computer is.
class PagesAsking extends BlocObserver {
  PagesAsking._();

  /// Forgets the pages of the test before.
  static void startOver() => Bloc.observer = _current = PagesAsking._();

  static PagesAsking _current = PagesAsking._();

  final _open = <AnswerCubit<Object>>{};

  /// Whether a page is reading what the phone kept, or asking for the newest.
  static bool get any => _current._open.any((page) {
    final AnswerState(:answer, :busy, :problem) = page.state;
    return busy || answer == null && problem == null;
  });

  @override
  void onCreate(BlocBase<dynamic> bloc) {
    super.onCreate(bloc);
    if (bloc is AnswerCubit) _open.add(bloc);
  }

  @override
  void onClose(BlocBase<dynamic> bloc) {
    super.onClose(bloc);
    _open.remove(bloc);
  }
}

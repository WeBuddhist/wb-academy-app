import 'dart:async';

import '../core/problem.dart';

/// Tells the server which videos the learner watched, which it can't see for
/// itself. Tries again until it knows, for as long as the course is open.
class WatchedVideos {
  /// [_tell] tells the server about the video with that id, and throws a
  /// [Problem] if it doesn't work. [_onKnown] hears when it did.
  WatchedVideos(this._tell, this._onKnown);

  /// How long the app waits before it tries again.
  static const _untilNextTry = Duration(seconds: 10);

  final Future<void> Function(String id) _tell;
  final void Function(String id) _onKnown;

  /// The ids of those that the server doesn't know yet.
  final _waiting = <String>{};
  bool _isTelling = false;
  bool _isOver = false;
  Timer? _nextTry;

  void add(String id) {
    if (_waiting.add(id)) unawaited(_tellAll());
  }

  Future<void> _tellAll() async {
    _nextTry?.cancel();
    if (_isTelling) return;
    _isTelling = true;
    final tried = <String>{};
    // Others can come meanwhile.
    String? id;
    while ((id = _waiting.difference(tried).firstOrNull) != null) {
      tried.add(id!);
      try {
        await _tell(id);
      } on Problem {
        continue;
      }
      _waiting.remove(id);
      _onKnown(id);
    }
    _isTelling = false;
    if (_waiting.isNotEmpty && !_isOver) {
      _nextTry = Timer(_untilNextTry, _tellAll);
    }
  }

  /// The course closes. What is on its way still counts.
  void close() {
    _isOver = true;
    _nextTry?.cancel();
  }
}

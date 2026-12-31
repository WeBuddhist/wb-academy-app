import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../core/problem.dart';
import '../core/server/server_connection.dart';
import '../core/server/web_session.dart';
import '../core/web_pages.dart';

class LessonViewState {
  const LessonViewState({
    this.isShown = false,
    this.busy = false,
    this.problem,
  });

  /// Whether the lesson itself is there, and not another page or none.
  final bool isShown;

  /// Whether the app is opening it.
  final bool busy;

  /// Why it isn't there.
  final Problem? problem;
}

/// Opens the web page of one lesson, with the learner signed in.
///
/// The page loads when this [open]s it, and stops when this closes. It counts
/// itself as read after a few seconds, even if nobody sees it.
class LessonViewCubit extends Cubit<LessonViewState> {
  LessonViewCubit(
    this._pages,
    this._session,
    this._address, {
    required this._onComplete,
    required this._onUnsent,
    required this._onLink,
    required this._onFailure,
    required this._tell,
    required this._ask,
  }) : super(const LessonViewState(busy: true));

  /// Says that a page that we stopped ourselves didn't load, on an iPhone.
  static const _stoppedByUs = {102, -999};

  /// How long a page that the learner left may still wait for the server. The
  /// script in it gives up sooner.
  static const _patience = Duration(seconds: 20);

  final WebPages _pages;
  final WebSession _session;
  final Uri _address;

  /// Called with the id of each block that the learner completes on the page.
  final void Function(String block) _onComplete;

  /// Called when the learner fills in something that would be lost if they left,
  /// and with false when nothing is.
  final void Function(bool isUnsent) _onUnsent;

  /// Called when the learner presses a link to another page.
  final void Function(Uri address) _onLink;

  /// Called when the server didn't take something that the learner sent. It is
  /// still on the page.
  final void Function(Problem problem) _onFailure;

  /// Shows what the page has to say.
  final Future<void> Function(String message) _tell;

  /// Shows what the page asks. Answers whether the learner agrees.
  final Future<bool> Function(String question) _ask;

  late final view = _pages.newView();

  /// Done when nothing on the page is on its way to the server any more.
  final _left = Completer<void>();

  bool _isReady = false;

  /// Whether the learner was signed in again since the page last showed. That
  /// helps once or not at all.
  bool _hasRenewed = false;
  bool _isDark = false;
  double _textScale = 1;

  /// Shows the page as the app looks, now and later.
  void look({
    required Color background,
    required bool isDark,
    required double textScale,
  }) {
    _isDark = isDark;
    _textScale = textScale;
    unawaited(view.setBackgroundColor(background));
    if (state.isShown) unawaited(_dress());
  }

  Future<void> _dress() async {
    await _run('wbLesson.setDark($_isDark)');
    if (_pages.needTextSize) await _run('wbLesson.setTextSize($_textScale)');
  }

  Future<void> _run(String script) async {
    try {
      await view.runJavaScript(script);
    } on PlatformException {
      // The page has gone.
    }
  }

  /// Opens the page, or tries again.
  Future<void> open() => _try(() async {
    if (!_isReady) await _prepare();
    _isReady = true;
    _hasRenewed = false;
    await _session.open();
    await _load();
  });

  @override
  Future<void> close() {
    unawaited(_leave());
    return super.close();
  }

  /// Ends the page, once the server has what the learner did last.
  Future<void> _leave() async {
    if (state.isShown) {
      await _run('wbLesson.leave()');
      await _left.future.timeout(_patience, onTimeout: () {});
      // The page would ask whether the learner wants to leave it.
      await _run('window.onbeforeunload = null');
    }
    await view.loadRequest(Uri.parse('about:blank'));
  }

  Future<void> _load() async {
    if (!isClosed) await view.loadRequest(_address);
  }

  Future<void> _try(Future<void> Function() action) async {
    if (isClosed) return;
    emit(LessonViewState(busy: true, problem: state.problem));
    try {
      await action();
    } on Problem catch (problem) {
      _fail(problem);
    } on PlatformException {
      // Such as an Android phone without a web view.
      _fail(ServerFailure.other);
    }
  }

  void _fail(Problem problem) {
    if (!isClosed) emit(LessonViewState(problem: problem));
  }

  Future<void> _prepare() async {
    final script = await rootBundle.loadString('assets/lesson_page.js');
    await view.setJavaScriptMode(JavaScriptMode.unrestricted);
    await view.addJavaScriptChannel(
      'WbLesson',
      onMessageReceived: (message) => _hear(jsonDecode(message.message)),
    );
    await view.setOnJavaScriptAlertDialog((it) => _tell(it.message));
    await view.setOnJavaScriptConfirmDialog((it) => _ask(it.message));
    final isEarly = await _pages.addScript(view, script);
    // The script ignores being added twice.
    Future<void> addLate(String _) async {
      if (!isEarly) await _run(script);
    }

    await view.setNavigationDelegate(
      NavigationDelegate(
        onPageStarted: addLate,
        onPageFinished: (address) async {
          await addLate(address);
          await _checkScript();
        },
        onNavigationRequest: _decide,
        onWebResourceError: _onError,
      ),
    );
  }

  /// A web view that is too old can't read the script. Then nobody would ever
  /// say that the lesson is there.
  Future<void> _checkScript() async {
    try {
      // An Android phone also calls a page finished that never began to load.
      // The web view is still blank then.
      final script = await view.runJavaScriptReturningResult(
        "location.protocol.startsWith('http') && typeof wbLesson",
      );
      if (state.busy && '$script'.contains('undefined')) {
        _fail(ServerFailure.other);
      }
    } on PlatformException {
      // The page has gone.
    }
  }

  /// A message from the script in the page.
  void _hear(Object? message) {
    switch (message) {
      // These also come after the learner left.
      case {'type': 'completed', 'block': final String block}:
        _onComplete(block);
      case {'type': 'signedOut'}:
        unawaited(_signInAgain());
      case {'type': 'left'}:
        if (!_left.isCompleted) _left.complete();
      case _ when isClosed:
        break;
      case {'type': 'unsent', 'isUnsent': final bool isUnsent}:
        _onUnsent(isUnsent);
      case {'type': 'failed', 'isOffline': final bool isOffline}:
        _onFailure(isOffline ? ServerFailure.offline : ServerFailure.other);
      case {'type': 'page', 'isLesson': true}:
        _hasRenewed = false;
        // It can also be the page once more, with nothing filled in.
        _onUnsent(false);
        unawaited(_show());
      case {'type': 'page'}:
        unawaited(_try(_signInAgainAndLoad));
    }
  }

  Future<void> _show() async {
    await _dress();
    if (!isClosed) emit(const LessonViewState(isShown: true));
  }

  /// If the sign-in to the website was lost, the server says that the lesson
  /// isn't there, or sends the learner to sign in.
  Future<void> _signInAgainAndLoad() async {
    if (_hasRenewed) throw ServerFailure.other;
    _hasRenewed = true;
    await _session.renew();
    await _load();
  }

  /// The page is still open, and holds back what it couldn't send. Loading it
  /// again would lose what the learner typed.
  Future<void> _signInAgain() async {
    try {
      await _session.renew();
    } on Problem {
      // The page gives up by itself after a while.
      return;
    }
    await _run('wbLesson.signedInAgain()');
  }

  NavigationDecision _decide(NavigationRequest request) {
    final address = Uri.tryParse(request.url);
    if (isClosed || !request.isMainFrame || address == null) {
      return NavigationDecision.navigate;
    }
    // The page's own, such as `about:blank`.
    if (const {
      'about',
      'blob',
      'data',
      'javascript',
    }.contains(address.scheme)) {
      return NavigationDecision.navigate;
    }
    final isSameSite = address.host == _address.host;
    if (state.isShown) {
      // Another place on the same page.
      if (isSameSite &&
          Uri.decodeFull(address.path) == Uri.decodeFull(_address.path)) {
        return NavigationDecision.navigate;
      }
      _onLink(address);
      return NavigationDecision.prevent;
    }
    if (isSameSite) return NavigationDecision.navigate;
    // To sign in, which can be on another site.
    unawaited(_try(_signInAgainAndLoad));
    return NavigationDecision.prevent;
  }

  void _onError(WebResourceError error) {
    if (isClosed || error.isForMainFrame != true) return;
    if (error.errorType == WebResourceErrorType.webContentProcessTerminated) {
      // An iPhone needed the memory. The page is blank until it loads again.
      unawaited(_try(_load));
    } else if (!state.isShown && !_stoppedByUs.contains(error.errorCode)) {
      _fail(ServerFailure.offline);
    }
  }
}

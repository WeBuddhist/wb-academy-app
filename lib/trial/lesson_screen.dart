import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import 'choose_files.dart';
import 'trial.dart';
import 'trial_server.dart';
import 'web_session.dart';

/// Shows a lesson as the page Open edX renders, and what we learn about it.
class LessonScreen extends StatefulWidget {
  const LessonScreen({
    required this.trial,
    required this.course,
    required this.lesson,
    super.key,
  });

  final Trial trial;
  final Course course;
  final Lesson lesson;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late final LessonResult _result = widget.trial.newResult(widget.lesson);
  late final WebViewController _page =
      WebViewController.fromPlatformCreationParams(
        WebViewPlatform.instance is WebKitWebViewPlatform
            // iPhones otherwise play every video in full screen.
            ? WebKitWebViewControllerCreationParams(
                allowsInlineMediaPlayback: true,
              )
            : const PlatformWebViewControllerCreationParams(),
      );
  final _sinceOpened = Stopwatch()..start();

  bool _shown = false;
  bool _hasRenewed = false;
  String? _problem;

  WebSession get _session => widget.trial.session;

  @override
  void initState() {
    super.initState();
    unawaited(_try(_open));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _page.setBackgroundColor(Theme.of(context).colorScheme.surface);
  }

  @override
  void dispose() {
    // The page would go on without the screen, and could still count as viewed.
    unawaited(_page.loadRequest(Uri.parse('about:blank')));
    super.dispose();
  }

  void _log(String event) =>
      _result.events.add('  ${_sinceOpened.elapsed.inSeconds}s $event');

  Future<void> _try(Future<void> Function() action) async {
    try {
      await action();
      if (mounted) setState(() => _problem = null);
    } on TrialProblem catch (problem) {
      _log(problem.message);
      if (mounted) setState(() => _problem = problem.message);
    }
  }

  Future<void> _open() async {
    final script = await rootBundle.loadString(
      'assets/trial/lesson_page.js',
      // A cached file never arrives in the second test that asks for it.
      cache: false,
    );
    await _page.setJavaScriptMode(JavaScriptMode.unrestricted);
    await _page.addJavaScriptChannel('WbLesson', onMessageReceived: _hear);
    await _page.setOnJavaScriptAlertDialog(
      (request) => _ask(request.message, canCancel: false),
    );
    await _page.setOnJavaScriptConfirmDialog(
      (request) => _ask(request.message, canCancel: true),
    );

    final platform = _page.platform;
    if (platform is AndroidWebViewController) {
      await platform.setOnShowFileSelector((request) {
        _log('File wanted: ${request.acceptTypes.join(' ')}');
        return chooseFiles(request);
      });
    }

    final early =
        widget.trial.addsScriptEarly &&
        await lessonPageChannel.invokeMethod<bool>('addScript', {
              'webView': switch (platform) {
                AndroidWebViewController() => platform.webViewIdentifier,
                WebKitWebViewController() => platform.webViewIdentifier,
                _ => 0,
              },
              'script': script,
            }) ==
            true;
    // The script ignores being added twice.
    void addLate(String _) {
      if (!early) unawaited(_page.runJavaScript(script));
    }

    await _page.setNavigationDelegate(
      NavigationDelegate(
        // On iPhone, the page before this one is still there at that moment.
        onPageStarted: platform is AndroidWebViewController ? addLate : null,
        onPageFinished: addLate,
        onNavigationRequest: _decide,
        onHttpError: (error) {
          final status = error.response?.statusCode;
          _log('Answer $status from ${error.request?.uri.path ?? 'the page'}');
        },
        onWebResourceError: (error) {
          // An iPhone reports a move that we stopped ourselves as error 102.
          if (error.isForMainFrame != true || error.errorCode == 102) return;
          _log("The page didn't load: ${error.description}");
          if (mounted && !_shown) {
            setState(() => _problem = "The page didn't load.");
          }
        },
      ),
    );

    widget.trial.webView = await _page.getUserAgent() ?? 'unknown';
    await _session.start();
    await _load();
  }

  Future<void> _load() async {
    if (mounted) await _page.loadRequest(widget.lesson.page);
  }

  Future<bool> _ask(String message, {required bool canCancel}) async {
    if (!mounted) return false;
    final accepted = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        content: Text(message),
        actions: [
          if (canCancel)
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('OK'),
          ),
        ],
      ),
    );
    return accepted ?? false;
  }

  NavigationDecision _decide(NavigationRequest request) {
    final lesson = widget.lesson.page;
    final target = Uri.tryParse(request.url);
    if (!request.isMainFrame || target == null || target.host.isEmpty) {
      return NavigationDecision.navigate;
    }
    final isSameSite = target.host == lesson.host;
    if (_shown) {
      final isSamePage =
          isSameSite &&
          Uri.decodeFull(target.path) == Uri.decodeFull(lesson.path);
      if (isSamePage) return NavigationDecision.navigate;
      _log('A link to ${isSameSite ? target.path : target.host}');
      return NavigationDecision.prevent;
    }
    if (isSameSite) return NavigationDecision.navigate;
    // The server sent us to sign in, which can be on another site.
    _log('Sent to ${target.host}');
    unawaited(_try(_signInAgainAndReload));
    return NavigationDecision.prevent;
  }

  /// A message from the script in the page.
  void _hear(JavaScriptMessage message) {
    if (!mounted) return;
    switch (jsonDecode(message.message)) {
      case {'type': 'page', 'isLesson': true, 'early': final bool early}:
        _log('Lesson shown, script ${early ? 'early' : 'late'}');
        setState(() {
          _shown = true;
          _hasRenewed = false;
          _problem = null;
        });
      case {'type': 'page'}:
        _log('Not a lesson page');
        unawaited(_try(_signInAgainAndReload));
      case {'type': 'signedOut'}:
        _log('Sign-in lost while the lesson was open');
        unawaited(_try(_signInAgain));
      case {
        'type': 'request',
        'block': final String block,
        'handler': final String handler,
        'status': final int status,
        'completes': final bool completes,
        'repeated': final bool repeated,
      }:
        final ours = widget.lesson.parts.contains(block);
        _log(
          [
            '$handler $status',
            if (completes) 'completes',
            if (block != widget.lesson.id) ours ? 'a part' : 'another lesson',
            if (repeated) 'repeated after signing in',
          ].join(', '),
        );
        if (completes && ours && !_result.isComplete) {
          setState(() => _result.isComplete = true);
          unawaited(_try(_askServer));
        }
    }
  }

  /// A lost sign-in looks the same as a lesson that isn't there, so this is
  /// worth one try and no more.
  Future<void> _signInAgainAndReload() async {
    if (_hasRenewed) {
      throw const TrialProblem("The server didn't show this lesson.");
    }
    _hasRenewed = true;
    await _session.renew();
    _log('Signed in again');
    await _load();
  }

  Future<void> _signInAgain() async {
    await _session.renew();
    _log('Signed in again');
    await _page.runJavaScript('wbLesson.signedInAgain()');
  }

  Future<void> _askServer() async {
    final agrees = await widget.trial.server.hasCompleted(
      widget.course,
      widget.lesson.id,
    );
    _log('The server says ${agrees ? 'complete' : 'not complete'}');
    _result.serverAgrees = agrees;
    if (mounted) setState(() {});
  }

  Future<void> _lose(String how, Future<void> Function() action) =>
      _try(() async {
        await action();
        _log('Test: $how');
        if (!mounted) return;
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('$how. Now use the lesson.')));
      });

  void _showEvents() => showModalBottomSheet<void>(
    context: context,
    builder: (_) => ListView(
      padding: const EdgeInsets.all(16),
      children: [for (final event in _result.events) Text(event)],
    ),
  );

  String get _status {
    if (_problem case final problem?) return problem;
    if (!_shown) return 'Opening the lesson…';
    if (!_result.isComplete) {
      return widget.lesson.isComplete
          ? LessonResult.alreadyComplete
          : 'Not complete yet';
    }
    return switch (_result.serverAgrees) {
      null => 'Complete. Asking the server…',
      true => 'Complete. The server agrees.',
      false => 'Complete here, but not on the server.',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.lesson.title),
        actions: [
          PopupMenuButton<VoidCallback>(
            tooltip: 'Test',
            onSelected: (action) => action(),
            itemBuilder: (_) => [
              PopupMenuItem(
                value: () => _lose('Sign-in ended', _session.endOnServer),
                child: const Text('End the sign-in on the server'),
              ),
              PopupMenuItem(
                value: () => _lose('Sign-in removed', _session.removeFromPhone),
                child: const Text('Remove the sign-in from the phone'),
              ),
              PopupMenuItem(
                value: () => _lose('Sign-in damaged', _session.damage),
                child: const Text('Damage the sign-in'),
              ),
              PopupMenuItem(
                value: () => _try(_askServer),
                child: const Text('Ask the server if it is complete'),
              ),
            ],
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: Stack(
              fit: StackFit.expand,
              children: [
                WebViewWidget(controller: _page),
                // Hides the "not found" page while we sign in again.
                if (!_shown)
                  ColoredBox(
                    color: Theme.of(context).colorScheme.surface,
                    child: _problem == null
                        ? const Center(child: CircularProgressIndicator())
                        : null,
                  ),
              ],
            ),
          ),
          Material(
            color: Theme.of(context).colorScheme.surfaceContainer,
            child: SafeArea(
              top: false,
              child: ListTile(
                title: Text(_status),
                trailing: const Icon(Icons.list),
                onTap: _showEvents,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

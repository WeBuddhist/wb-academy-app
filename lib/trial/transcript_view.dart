import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import 'course_player.dart';
import 'transcript.dart';
import 'trial_server.dart';

/// Shows a video's transcript in a language the learner chooses. The line
/// being spoken is marked, and tapping a line goes to it.
class TranscriptView extends StatefulWidget {
  const TranscriptView({
    required this.server,
    required this.transcripts,
    required this.player,
    super.key,
  });

  final TrialServer server;

  /// Where each language's transcript is.
  final Map<String, Uri> transcripts;
  final CoursePlayer player;

  @override
  State<TranscriptView> createState() => _TranscriptViewState();
}

class _TranscriptViewState extends State<TranscriptView> {
  final _spokenLine = GlobalKey();
  late String _language;
  List<TranscriptLine> _lines = const [];
  int _spoken = -1;
  String? _problem;

  @override
  void initState() {
    super.initState();
    final phone = PlatformDispatcher.instance.locale.languageCode;
    unawaited(
      _load(
        widget.transcripts.containsKey(phone)
            ? phone
            : widget.transcripts.keys.first,
      ),
    );
    widget.player.playback.addListener(_follow);
  }

  @override
  void didUpdateWidget(TranscriptView old) {
    super.didUpdateWidget(old);
    if (old.player == widget.player) return;
    old.player.playback.removeListener(_follow);
    widget.player.playback.addListener(_follow);
  }

  @override
  void dispose() {
    widget.player.playback.removeListener(_follow);
    super.dispose();
  }

  Future<void> _load(String language) async {
    _language = language;
    var lines = const <TranscriptLine>[];
    String? problem;
    try {
      final file = await widget.server.transcript(
        widget.transcripts[language]!,
      );
      lines = readSrt(file);
      if (lines.isEmpty) problem = 'The transcript has no lines with a time';
    } on TrialProblem catch (it) {
      problem = it.message;
    }
    // The learner may have chosen another language by now.
    if (!mounted || _language != language) return;
    setState(() {
      _lines = lines;
      _problem = problem;
      _spoken = -1;
    });
    _follow();
  }

  void _follow() {
    final position = widget.player.playback.value.position;
    final spoken = _lines.lastIndexWhere((line) => line.start <= position);
    if (spoken == _spoken) return;
    setState(() => _spoken = spoken);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_spokenLine.currentContext case final line?) {
        unawaited(
          Scrollable.ensureVisible(
            line,
            alignment: 0.3,
            duration: const Duration(milliseconds: 200),
          ),
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Wrap(
            spacing: 8,
            children: [
              for (final language in widget.transcripts.keys)
                ChoiceChip(
                  label: Text(language),
                  selected: language == _language,
                  onSelected: (_) => setState(() => unawaited(_load(language))),
                ),
            ],
          ),
        ),
        if (_problem case final problem?) ListTile(title: Text(problem)),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                for (final (index, line) in _lines.indexed)
                  ListTile(
                    key: index == _spoken ? _spokenLine : null,
                    title: Text(line.text),
                    selected: index == _spoken,
                    onTap: () => widget.player.seek(line.start),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

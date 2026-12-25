import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'courses_screen.dart';
import 'trial_server.dart';
import 'video.dart';
import 'video_screen.dart';
import 'video_trial.dart';

class VideosScreen extends StatefulWidget {
  const VideosScreen({required this.trial, required this.course, super.key});

  final VideoTrial trial;
  final Course course;

  @override
  State<VideosScreen> createState() => _VideosScreenState();
}

class _VideosScreenState extends State<VideosScreen> {
  static String _detailsOf(Video video) {
    if (video.onlyOnWebsite) return 'Only on the website';
    final sources = video.sources.map((source) => source.label).join(', ');
    final languages = video.transcripts.keys.join(', ');
    return '${sources.isEmpty ? 'Nothing to play' : sources}. '
        '${languages.isEmpty ? 'No transcripts' : 'Transcripts: $languages'}';
  }

  void _copyResults() {
    unawaited(Clipboard.setData(ClipboardData(text: widget.trial.report())));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Results copied')));
  }

  void _remove(Video video) =>
      setState(() => widget.trial.kept.fileOf(video).deleteSync());

  Widget _row(Video video) {
    final copy = widget.trial.kept.downloadOf(video);
    final download = widget.trial.downloads.value[video.id];
    final state = download?.state ?? copy?.label;
    return ListTile(
      title: Text(video.title),
      subtitle: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [Text(_detailsOf(video)), if (state != null) Text(state)],
      ),
      trailing: copy != null
          ? IconButton(
              onPressed: () => _remove(video),
              tooltip: 'Remove ${video.title}',
              icon: const Icon(Icons.delete_outline),
            )
          : video.downloadable != null
          ? IconButton(
              onPressed: download?.isRunning ?? false
                  ? null
                  : () => unawaited(widget.trial.download(video)),
              tooltip: 'Download ${video.title}',
              icon: const Icon(Icons.download),
            )
          : null,
      enabled: video.sources.isNotEmpty,
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => VideoScreen(
            trial: widget.trial,
            course: widget.course,
            video: video,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.course.name),
        actions: [
          IconButton(
            onPressed: _copyResults,
            tooltip: 'Copy the results',
            icon: const Icon(Icons.copy),
          ),
        ],
      ),
      body: Loaded(
        load: () => widget.trial.server.videos(widget.course),
        builder: (videos) => ListenableBuilder(
          listenable: widget.trial.downloads,
          builder: (_, _) => ListView(
            children: [
              if (videos.isEmpty)
                const ListTile(title: Text('This course has no videos')),
              ...videos.map(_row),
            ],
          ),
        ),
      ),
    );
  }
}

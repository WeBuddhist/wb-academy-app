import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'courses_screen.dart';
import 'lesson_screen.dart';
import 'trial.dart';
import 'trial_server.dart';

class LessonsScreen extends StatefulWidget {
  const LessonsScreen({required this.trial, required this.course, super.key});

  final Trial trial;
  final Course course;

  @override
  State<LessonsScreen> createState() => _LessonsScreenState();
}

class _LessonsScreenState extends State<LessonsScreen> {
  Future<void> _open(Lesson lesson) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => LessonScreen(
          trial: widget.trial,
          course: widget.course,
          lesson: lesson,
        ),
      ),
    );
    // Shows the lesson's new result.
    if (mounted) setState(() {});
  }

  void _copyResults() {
    Clipboard.setData(ClipboardData(text: widget.trial.report()));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Results copied')));
  }

  @override
  Widget build(BuildContext context) {
    final trial = widget.trial;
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
        load: () => trial.server.lessons(widget.course),
        builder: (lessons) => ListView(
          children: [
            SwitchListTile(
              title: const Text('Add our script early'),
              subtitle: const Text('Off: as late as Flutter alone would'),
              value: trial.addsScriptEarly,
              onChanged: (value) => setState(() {
                trial.addsScriptEarly = value;
              }),
            ),
            for (final group in {for (final it in lessons) it.group}) ...[
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 24, 16, 0),
                child: Text(
                  group,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              for (final lesson in lessons.where((it) => it.group == group))
                ListTile(
                  title: Text(lesson.title),
                  subtitle: Text(trial.summaryOf(lesson)),
                  onTap: () => _open(lesson),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'lesson_screen.dart';
import 'trial.dart';
import 'trial_server.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({required this.trial, super.key});

  final Trial trial;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Courses')),
      body: _Loaded(
        load: trial.server.courses,
        builder: (courses) => ListView(
          children: [
            if (courses.isEmpty)
              const ListTile(
                title: Text("This account hasn't joined a course"),
              ),
            for (final course in courses)
              ListTile(
                title: Text(course.name),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => LessonsScreen(trial: trial, course: course),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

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
      body: _Loaded(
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

/// Shows what [load] returns, or what went wrong with a way to try again.
class _Loaded<T> extends StatefulWidget {
  const _Loaded({required this.load, required this.builder});

  final Future<T> Function() load;
  final Widget Function(T) builder;

  @override
  State<_Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<_Loaded<T>> {
  late Future<T> _loading = widget.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<T>(
      future: _loading,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasData) return widget.builder(snapshot.data as T);
        final problem = snapshot.error;
        return Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(problem is TrialProblem ? problem.message : '$problem'),
              TextButton(
                onPressed: () => setState(() {
                  _loading = widget.load();
                }),
                child: const Text('Try again'),
              ),
            ],
          ),
        );
      },
    );
  }
}

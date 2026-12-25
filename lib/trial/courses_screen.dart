import 'package:material_ui/material_ui.dart';

import 'trial_server.dart';

class CoursesScreen extends StatelessWidget {
  const CoursesScreen({
    required this.server,
    required this.openCourse,
    super.key,
  });

  final TrialServer server;
  final Widget Function(Course) openCourse;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Courses')),
      body: Loaded(
        load: server.courses,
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
                  MaterialPageRoute<void>(builder: (_) => openCourse(course)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Shows what [load] returns, or what went wrong with a way to try again.
class Loaded<T> extends StatefulWidget {
  const Loaded({required this.load, required this.builder, super.key});

  final Future<T> Function() load;
  final Widget Function(T) builder;

  @override
  State<Loaded<T>> createState() => _LoadedState<T>();
}

class _LoadedState<T> extends State<Loaded<T>> {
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

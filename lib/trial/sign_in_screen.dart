import 'package:material_ui/material_ui.dart';

import 'courses_screen.dart';
import 'trial_server.dart';

class SignInScreen extends StatefulWidget {
  const SignInScreen({
    required this.title,
    required this.server,
    required this.openCourse,
    super.key,
  });

  final String title;
  final TrialServer server;

  /// The screen for a course, which differs between the trials.
  final Widget Function(Course) openCourse;

  @override
  State<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends State<SignInScreen> {
  final _username = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _problem;

  @override
  void dispose() {
    _username.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    setState(() {
      _busy = true;
      _problem = null;
    });
    try {
      await widget.server.signIn(_username.text.trim(), _password.text);
      _password.clear();
      if (!mounted) return;
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => CoursesScreen(
            server: widget.server,
            openCourse: widget.openCourse,
          ),
        ),
      );
    } on TrialProblem catch (problem) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _problem = problem.message;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final server = widget.server.settings.server;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Text('Use an account on ${server.host} that has joined a course.'),
          const SizedBox(height: 16),
          TextField(
            controller: _username,
            decoration: const InputDecoration(labelText: 'Email or username'),
            keyboardType: TextInputType.emailAddress,
            autocorrect: false,
            enabled: !_busy,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _password,
            decoration: const InputDecoration(labelText: 'Password'),
            obscureText: true,
            enabled: !_busy,
            onSubmitted: (_) => _signIn(),
          ),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: _busy ? null : _signIn,
            child: const Text('Sign in'),
          ),
          if (_problem case final problem?) ...[
            const SizedBox(height: 16),
            Text(
              problem,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ],
        ],
      ),
    );
  }
}

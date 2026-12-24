import 'package:material_ui/material_ui.dart';

import '../core/server/server_check.dart';
import '../core/settings/app_settings.dart';

/// Placeholder until sign-in is built in stage 1.
///
/// Don't copy its shape. It calls the server directly only because it will be
/// deleted: real screens go through a Cubit and a repository.
class StartScreen extends StatelessWidget {
  const StartScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Image.asset(
                  'assets/images/logo.png',
                  width: 160,
                  excludeFromSemantics: true,
                ),
                const SizedBox(height: 24),
                Text(
                  settings.appName,
                  style: text.headlineMedium,
                  textAlign: TextAlign.center,
                ),
                if (settings.showsServer) ...[
                  const SizedBox(height: 24),
                  _ServerStatus(server: settings.server),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ServerStatus extends StatefulWidget {
  const _ServerStatus({required this.server});

  final Uri server;

  @override
  State<_ServerStatus> createState() => _ServerStatusState();
}

class _ServerStatusState extends State<_ServerStatus> {
  late Future<bool> _reachable = isServerReachable(widget.server);

  void _checkAgain() {
    setState(() {
      _reachable = isServerReachable(widget.server);
    });
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<bool>(
      future: _reachable,
      builder: (context, snapshot) {
        final checking = snapshot.connectionState != ConnectionState.done;
        final status = checking
            ? 'Checking the server…'
            : snapshot.data ?? false
            ? 'Server connected'
            : 'Server not reachable';
        return Column(
          children: [
            Text('${widget.server}', textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(status, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            TextButton(
              onPressed: checking ? null : _checkAgain,
              child: const Text('Check again'),
            ),
          ],
        );
      },
    );
  }
}

import 'package:material_ui/material_ui.dart';

import '../core/parts/buttons.dart';
import '../core/server/server_check.dart';

/// Tells testers and developers which server the app uses, and whether it
/// answers. Learners never see it.
///
/// A tool, not a feature: only here does a widget ask the server directly.
class ServerStatus extends StatefulWidget {
  const ServerStatus({required this.server, super.key});

  final Uri server;

  @override
  State<ServerStatus> createState() => _ServerStatusState();
}

class _ServerStatusState extends State<ServerStatus> {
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
            LinkButton(
              onPressed: checking ? null : _checkAgain,
              child: const Text('Check again'),
            ),
          ],
        );
      },
    );
  }
}

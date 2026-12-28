import 'package:material_ui/material_ui.dart';

import '../core/settings/app_settings.dart';
import 'server_status.dart';
import 'sign_in_screen.dart';

/// The first screen for someone who isn't signed in.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({required this.settings, super.key});

  final AppSettings settings;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 480),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Image.asset(
                    'assets/images/logo.png',
                    height: 120,
                    excludeFromSemantics: true,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    settings.appName,
                    style: text.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Buddhist studies, Tibetan language, and global skills '
                    'made accessible anywhere.',
                    style: text.titleLarge,
                  ),
                  const SizedBox(height: 32),
                  FilledButton(
                    onPressed: () =>
                        Navigator.of(context).push(SignInScreen.route()),
                    child: const Text('Sign in'),
                  ),
                  if (settings.showsServer) ...[
                    const SizedBox(height: 24),
                    ServerStatus(server: settings.server),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

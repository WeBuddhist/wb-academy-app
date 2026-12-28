import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';

/// What is behind the screens before sign-in, as on the website: sand with a
/// soft light and a large, faint logo.
class WelcomeBackdrop extends StatelessWidget {
  const WelcomeBackdrop({required this.child, super.key});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final light = Theme.of(context).brightness == Brightness.light;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0.4, -0.2),
          radius: 1.2,
          colors: light
              ? const [Brand.glow, Brand.sand]
              : const [Brand.cocoa, Brand.espresso],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          const Positioned(
            top: 48,
            right: -120,
            width: 360,
            child: Opacity(
              opacity: 0.12,
              child: Image(
                image: AssetImage('assets/images/logo.png'),
                excludeFromSemantics: true,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

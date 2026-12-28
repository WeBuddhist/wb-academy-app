import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';

/// The layout of every screen for someone who isn't signed in: [top], a back
/// button if not said otherwise, stays at the top. [child] is in the middle and
/// scrolls if it doesn't fit.
class SignedOutPage extends StatelessWidget {
  const SignedOutPage({
    this.top = const Align(
      alignment: AlignmentDirectional.centerStart,
      child: BackButton(),
    ),
    required this.child,
    super.key,
  });

  final Widget top;
  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _Backdrop(
      child: SafeArea(
        child: Column(
          children: [
            top,
            Expanded(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 480),
                    child: child,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

/// As on the website: sand with a soft light and a large, faint logo.
class _Backdrop extends StatelessWidget {
  const _Backdrop({required this.child});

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

import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../core/brand.dart';
import '../core/parts/buttons.dart';

/// The layout of every screen for someone who isn't signed in: [top], a back
/// button if not said otherwise, stays at the top. [child] is in the middle, and
/// [bottom] below it, near the thumb. Both scroll if they don't fit.
class SignedOutPage extends StatelessWidget {
  const SignedOutPage({
    this.top = const Align(
      alignment: AlignmentDirectional.centerStart,
      child: GoBack(),
    ),
    required this.child,
    this.bottom,
    super.key,
  });

  static const _around = 24.0;

  /// On a tablet, [bottom] stays closer to [child] than the edge of the screen.
  static const _highest = 720.0;

  final Widget top;
  final Widget child;
  final Widget? bottom;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: _Backdrop(
      child: SafeArea(
        child: Column(
          children: [
            top,
            Expanded(
              child: LayoutBuilder(
                builder: (context, space) => Center(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(_around),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        maxWidth: 480,
                        minHeight: bottom == null
                            ? 0
                            : max(
                                0,
                                min(space.maxHeight, _highest) - 2 * _around,
                              ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (bottom != null) const SizedBox.shrink(),
                          child,
                          ?bottom,
                        ],
                      ),
                    ),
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

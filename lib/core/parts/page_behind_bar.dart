import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A page that goes on behind what is at the bottom of the screen: the bar with the
/// tabs, or an iPhone's own line.
///
/// To what someone moves with a keyboard or a screen reader, the page scrolls by
/// itself. Flutter then takes the edge of the screen for that of the page, and
/// would stop with it behind the bar. Here it stops above it. What is at the top is
/// one of the [slivers], so Flutter knows about that.
class PageBehindBar extends CustomScrollView {
  const PageBehindBar({super.physics, super.slivers, super.key});

  @override
  Widget buildViewport(
    BuildContext context,
    ViewportOffset offset,
    AxisDirection axisDirection,
    List<Widget> slivers,
  ) => _Viewport(
    axisDirection: axisDirection,
    offset: offset,
    slivers: slivers,
    below: MediaQuery.paddingOf(context).bottom,
  );
}

class _Viewport extends Viewport {
  _Viewport({
    required super.axisDirection,
    required super.offset,
    required super.slivers,
    required this.below,
  });

  /// How much of the page is behind the bar.
  final double below;

  @override
  RenderViewport createRenderObject(BuildContext context) => _RenderViewport(
    axisDirection: axisDirection,
    crossAxisDirection: Viewport.getDefaultCrossAxisDirection(
      context,
      axisDirection,
    ),
    offset: offset,
    below: below,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderViewport renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject.below = below;
  }
}

class _RenderViewport extends RenderViewport {
  _RenderViewport({
    required super.axisDirection,
    required super.crossAxisDirection,
    required super.offset,
    required this.below,
  });

  double below;

  /// Where to scroll to show [target]. It counts as larger than it is, by what
  /// the bar would hide.
  @override
  RevealedOffset getOffsetToReveal(
    RenderObject target,
    double alignment, {
    Rect? rect,
    Axis? axis,
  }) {
    final Rect(:left, :top, :right, :bottom) = rect ?? target.paintBounds;
    return super.getOffsetToReveal(
      target,
      alignment,
      rect: Rect.fromLTRB(left, top, right, bottom + below),
      axis: axis,
    );
  }
}

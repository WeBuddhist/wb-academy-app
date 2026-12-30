import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

/// A page that goes on behind what is at the edges of the screen: an iPhone's bar
/// at the top, and the bar with the tabs or an iPhone's own line at the bottom.
///
/// To what someone moves with a keyboard or a screen reader, the page scrolls by
/// itself. Flutter then takes the edges of the screen for those of the page, and
/// would stop with it behind a bar. Here it stops between them.
class PageBehindBar extends CustomScrollView {
  const PageBehindBar({
    required this.above,
    super.physics,
    super.slivers,
    super.key,
  });

  /// How much of the page the bar at the top covers. Zero if that bar is one of
  /// the [slivers], because Flutter knows about those.
  final double above;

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
    above: above,
    below: MediaQuery.paddingOf(context).bottom,
  );
}

class _Viewport extends Viewport {
  _Viewport({
    required super.axisDirection,
    required super.offset,
    required super.slivers,
    required this.above,
    required this.below,
  });

  /// How much of the page is behind a bar at the top, and at the bottom.
  final double above;
  final double below;

  @override
  RenderViewport createRenderObject(BuildContext context) => _RenderViewport(
    axisDirection: axisDirection,
    crossAxisDirection: Viewport.getDefaultCrossAxisDirection(
      context,
      axisDirection,
    ),
    offset: offset,
    above: above,
    below: below,
  );

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderViewport renderObject,
  ) {
    super.updateRenderObject(context, renderObject);
    renderObject
      ..above = above
      ..below = below;
  }
}

class _RenderViewport extends RenderViewport {
  _RenderViewport({
    required super.axisDirection,
    required super.crossAxisDirection,
    required super.offset,
    required this.above,
    required this.below,
  });

  double above;
  double below;

  /// Where to scroll to show [target]. It counts as larger than it is, by what
  /// the bars would hide.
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
      rect: Rect.fromLTRB(left, top - above, right, bottom + below),
      axis: axis,
    );
  }
}

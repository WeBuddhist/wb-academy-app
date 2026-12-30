import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../core/announce.dart';
import '../core/motion.dart';
import '../core/parts/app_icon.dart';
import '../core/parts/buttons.dart';
import '../l10n/texts.dart';

/// Cards beside each other, of which one shows. The learner swipes to the next one,
/// or uses the arrows below.
class SwipedCards extends StatefulWidget {
  const SwipedCards({
    required this.cards,
    required this.first,
    required this.onShow,
    required this.sides,
    super.key,
  });

  /// By what each is about. Always as many.
  final Map<String, Widget> cards;

  /// Which one shows at first, counted from 0.
  final int first;

  /// Called with each one that shows after that.
  final ValueChanged<int> onShow;

  /// The space to leave on both sides, from the page.
  final EdgeInsets sides;

  @override
  State<SwipedCards> createState() => _SwipedCardsState();
}

class _SwipedCardsState extends State<SwipedCards> {
  late final _scroll = PageController(initialPage: widget.first);
  late int _shown = widget.first;
  bool _hasMoved = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      final shown = _scroll.page!.round();
      if (shown == _shown) return;
      setState(() {
        _shown = shown;
        _hasMoved = true;
      });
      widget.onShow(shown);
      announce(context, widget.cards.keys.elementAt(shown));
    });
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  void _show(int index) => prefersStillness(context)
      ? _scroll.jumpToPage(index)
      : _scroll.animateToPage(
          index,
          duration: gentle,
          curve: Curves.easeOutCubic,
        );

  @override
  Widget build(BuildContext context) {
    final texts = Texts.of(context);
    final SwipedCards(:cards, :sides) = widget;
    return Column(
      children: [
        LayoutBuilder(
          builder: (context, space) {
            if (_scroll.hasClients) {
              // Stays at the same card when the width changes. By itself, the row
              // would first cut off how far it had moved in the old width.
              _scroll.position.applyViewportDimension(space.maxWidth);
            }
            return SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              controller: _scroll,
              physics: const PageScrollPhysics(),
              child: _EquallyHigh(
                width: space.maxWidth,
                children: [
                  for (final (index, card) in cards.values.indexed)
                    Padding(
                      // The space above and below is for the shadow.
                      padding: sides.copyWith(top: 4, bottom: 8),
                      child: _OnlyIfShown(
                        isShown: index == _shown,
                        child: card,
                      ),
                    ),
                ],
              ),
            );
          },
        ),
        Padding(
          padding: sides,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            spacing: 8,
            children: [
              IconAction(
                icon: AppIcon.previous,
                label: texts.courseAccessibilityCarouselPreviousSlideButton,
                onPressed: _shown > 0 ? () => _show(_shown - 1) : null,
              ),
              Semantics(
                label: cards.keys.elementAt(_shown),
                // Android's screen reader says it when it changes. See announce
                // for an iPhone's.
                liveRegion:
                    _hasMoved && !MediaQuery.supportsAnnounceOf(context),
                child: _Dots(count: cards.length, shown: _shown),
              ),
              IconAction(
                icon: AppIcon.leadsOn,
                label: texts.courseAccessibilityCarouselNextSlideButton,
                onPressed: _shown < cards.length - 1
                    ? () => _show(_shown + 1)
                    : null,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Keeps a screen reader and a keyboard away from a card beside the screen. They
/// would otherwise pull half of it into view.
class _OnlyIfShown extends StatelessWidget {
  const _OnlyIfShown({required this.isShown, required this.child});

  final bool isShown;
  final Widget child;

  @override
  Widget build(BuildContext context) => ExcludeFocus(
    excluding: !isShown,
    child: ExcludeSemantics(excluding: !isShown, child: child),
  );
}

/// How many cards there are, and which one shows.
class _Dots extends StatelessWidget {
  const _Dots({required this.count, required this.shown});

  final int count;
  final int shown;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        for (var i = 0; i < count; i++)
          AnimatedContainer(
            duration: motion(context, quick),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: i == shown ? colors.secondary : colors.outlineVariant,
              shape: BoxShape.circle,
            ),
          ),
      ],
    );
  }
}

/// Puts its [children] beside each other, each [width] wide, and all as high as the
/// highest, so that the arrows below stay in place.
///
/// An [IntrinsicHeight] would do, if Android's rows didn't say that they are lower
/// than they are.
class _EquallyHigh extends MultiChildRenderObjectWidget {
  const _EquallyHigh({required this.width, required super.children});

  final double width;

  @override
  _RenderEquallyHigh createRenderObject(BuildContext context) =>
      _RenderEquallyHigh(width);

  @override
  void updateRenderObject(BuildContext context, _RenderEquallyHigh row) =>
      row.width = width;
}

class _PlaceInRow extends ContainerBoxParentData<RenderBox> {}

class _RenderEquallyHigh extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _PlaceInRow>,
        RenderBoxContainerDefaultsMixin<RenderBox, _PlaceInRow> {
  _RenderEquallyHigh(this._width);

  double _width;
  set width(double width) {
    if (width == _width) return;
    _width = width;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _PlaceInRow) child.parentData = _PlaceInRow();
  }

  @override
  void performLayout() {
    final children = getChildrenAsList();
    var height = 0.0;
    for (final child in children) {
      child.layout(
        BoxConstraints.tightFor(width: _width),
        parentUsesSize: true,
      );
      height = max(height, child.size.height);
    }
    for (final (index, child) in children.indexed) {
      child.layout(
        // Not tight, or this row isn't told when a card gets higher.
        BoxConstraints(minWidth: _width, maxWidth: _width, minHeight: height),
        parentUsesSize: true,
      );
      (child.parentData! as _PlaceInRow).offset = Offset(index * _width, 0);
    }
    size = constraints.constrain(Size(children.length * _width, height));
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

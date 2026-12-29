import 'dart:math';

import 'package:flutter/widgets.dart';

/// The space to leave on both sides of a page of this [width]. [edges] can't be
/// used, such as beside the camera of a phone held sideways. A tablet leaves
/// more.
EdgeInsets pageSides(double width, EdgeInsets edges) {
  const widest = 800.0;
  const least = 16.0;
  final space = max(least, (width - edges.horizontal - widest) / 2);
  return EdgeInsets.only(left: edges.left + space, right: edges.right + space);
}

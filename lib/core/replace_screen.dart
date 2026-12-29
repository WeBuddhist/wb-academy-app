import 'dart:async';

import 'package:flutter/widgets.dart';

/// Opens [next] in place of the screen that [context] is on.
///
/// Does nothing if that screen is closing already. [next] would then replace the
/// first screen of the app, which is the one that notices a sign-in.
void replaceScreen(BuildContext context, Route<void> next) {
  if (ModalRoute.isCurrentOf(context) ?? false) {
    unawaited(Navigator.of(context).pushReplacement(next));
  }
}

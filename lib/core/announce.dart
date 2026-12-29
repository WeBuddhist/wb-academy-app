import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// Has the screen reader of an iPhone say [message] now.
///
/// Android's reads mistakes under fields and [AnnouncedText] by itself.
void announce(BuildContext context, String message) {
  if (!MediaQuery.supportsAnnounceOf(context)) return;
  unawaited(
    SemanticsService.sendAnnouncement(
      View.of(context),
      message,
      Directionality.of(context),
    ),
  );
}

/// Text that a screen reader says as soon as it shows. It says nothing if the
/// learner is on another page by then.
class AnnouncedText extends StatefulWidget {
  const AnnouncedText(this.text, {this.style, super.key});

  final String text;
  final TextStyle? style;

  @override
  State<AnnouncedText> createState() => _AnnouncedTextState();
}

class _AnnouncedTextState extends State<AnnouncedText> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !Visibility.of(context)) return;
      if (ModalRoute.isCurrentOf(context) ?? true) {
        announce(context, widget.text);
      }
    });
  }

  @override
  Widget build(BuildContext context) => Semantics(
    // Or an iPhone's says it twice.
    liveRegion: !MediaQuery.supportsAnnounceOf(context),
    child: Text(widget.text, style: widget.style),
  );
}

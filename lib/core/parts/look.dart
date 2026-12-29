import 'package:material_ui/material_ui.dart';

/// Whether the parts in this folder draw Cupertino, Apple's look, or Material,
/// Google's. Only they need to ask.
bool usesCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

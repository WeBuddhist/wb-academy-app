import 'package:material_ui/material_ui.dart';

/// Whether the parts in this folder draw Cupertino, Apple's look, or Material,
/// Google's. Screens leave that choice to these parts.
bool usesCupertino(BuildContext context) =>
    Theme.of(context).platform == TargetPlatform.iOS;

/// The letters and icons of what can't be used now. Material fades its own.
Color faded(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface.withValues(alpha: 0.38);

import 'package:material_ui/material_ui.dart';

/// Lets someone pick one of [options] from a sheet at the bottom of the screen.
///
/// Returns null if they close it without picking.
Future<T?> choose<T>(
  BuildContext context, {
  required String title,
  required Map<T, Text> options,
  required T current,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  showDragHandle: true,
  builder: (context) => SafeArea(
    child: SingleChildScrollView(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Semantics(
              header: true,
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          for (final MapEntry(key: option, value: text) in options.entries)
            ListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 24),
              title: text,
              selected: option == current,
              trailing: option == current ? const Icon(Icons.check) : null,
              onTap: () => Navigator.pop(context, option),
            ),
        ],
      ),
    ),
  ),
);

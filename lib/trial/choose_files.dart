import 'package:file_selector/file_selector.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';

/// Lets the learner choose files for a page on Android, where the web view has
/// no file picker of its own. Returns their addresses, or nothing on cancel.
Future<List<String>> chooseFiles(FileSelectorParams request) async {
  // A page may list endings such as `.pdf`, or types such as `image/*`.
  final accepted = request.acceptTypes
      .expand((types) => types.split(','))
      .map((type) => type.trim())
      .where((type) => type.isNotEmpty);
  final types = XTypeGroup(
    extensions: accepted.where((type) => type.startsWith('.')).toList(),
    mimeTypes: accepted.where((type) => type.contains('/')).toList(),
  );
  final groups = accepted.isEmpty ? const <XTypeGroup>[] : [types];
  try {
    final files = request.mode == FileSelectorMode.openMultiple
        ? await openFiles(acceptedTypeGroups: groups)
        : [?await openFile(acceptedTypeGroups: groups)];
    return [for (final file in files) Uri.file(file.path).toString()];
  } on Exception {
    // The page's file button stops working for good if it gets no answer.
    return const [];
  }
}

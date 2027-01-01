import '../core/problem.dart';
import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import 'playback.dart';

/// Knows whether the files of our own videos can be had.
class FileRepository {
  FileRepository(this._server);

  final ServerClient _server;

  /// Why the phone's player gave up on the file at [address]. It doesn't say
  /// whether the file or the internet is to blame.
  Future<Problem> whyNot(Uri address) async {
    // No phone plays what isn't encrypted, however good the internet is.
    if (!address.isScheme('https')) return VideoProblem.other;
    try {
      // The server chooses the address, which can be that of another site, so the
      // learner's sign-in doesn't go there.
      await _server.sendAsVisitor('HEAD', '$address');
      return VideoProblem.other;
    } on ServerFailure catch (failure) {
      return failure;
    }
  }
}

import '../core/server/server_client.dart';
import '../core/server/server_connection.dart';
import 'transcript.dart';

/// Knows the transcripts of videos.
class TranscriptRepository {
  TranscriptRepository(this._server);

  final ServerClient _server;

  /// The transcript at [address]. Empty if there is none, or if it doesn't come: a
  /// video is worth watching without.
  Future<List<TranscriptLine>> at(Uri address) async {
    try {
      // Anyone may read it. The server chooses the address, which can be that of
      // another site, so the learner's sign-in doesn't go there.
      final answer = await _server.sendAsVisitor('GET', '$address');
      return answer.status == 200 ? readTranscript(answer.text) : const [];
    } on ServerFailure {
      return const [];
    }
  }
}

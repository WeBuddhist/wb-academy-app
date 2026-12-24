import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:wb_academy/core/server/server_check.dart';

void main() {
  late HttpServer server;
  late int status;

  setUp(() async {
    server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) {
      request.response.statusCode = request.uri.path == '/heartbeat'
          ? status
          : HttpStatus.notFound;
      request.response.close();
    });
  });

  tearDown(() => server.close(force: true));

  Uri address() => Uri.parse('http://127.0.0.1:${server.port}');

  test('a healthy server is reachable', () async {
    status = HttpStatus.ok;
    expect(await isServerReachable(address()), isTrue);
  });

  test('a server with problems is not reachable', () async {
    status = HttpStatus.serviceUnavailable;
    expect(await isServerReachable(address()), isFalse);
  });

  test(
    'a server that stalls after answering does not hang the check',
    () async {
      final stalling = await ServerSocket.bind(InternetAddress.loopbackIPv4, 0);
      addTearDown(stalling.close);
      stalling.listen((socket) {
        socket.write('HTTP/1.1 200 OK\r\nContent-Length: 100\r\n\r\n{');
        socket.listen((_) {}, onError: (_) {});
      });

      final address = Uri.parse('http://127.0.0.1:${stalling.port}');
      final check = isServerReachable(address);

      expect(await check.timeout(const Duration(seconds: 5)), isTrue);
    },
  );

  test('a stopped server is not reachable', () async {
    final stopped = address();
    await server.close(force: true);
    expect(await isServerReachable(stopped), isFalse);
  });
}

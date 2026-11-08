@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:test/test.dart';
import 'package:tf_sync/http_mailbox.dart';
import 'package:tf_sync/testing.dart';

final PairingKeys keys = PairingSecret.generate(random: Random(21)).derive();

void main() {
  test('a request whose body never finishes is dropped, not held forever',
      () async {
    final hub = InMemoryMailboxHub();
    final server = HttpMailboxServer(
      storeFor: hub.mailbox,
      keys: keys,
      address: InternetAddress.loopbackIPv4,
      readTimeout: const Duration(milliseconds: 300),
    );
    await server.start();
    addTearDown(server.stop);

    // ignore: close_sinks
    final socket = await Socket.connect(
      InternetAddress.loopbackIPv4,
      server.port,
    );
    final closed = Completer<void>();
    socket.listen((_) {}, onDone: closed.complete, onError: (_) {});
    final ts = DateTime.now().millisecondsSinceEpoch;
    socket.write(
      'PUT /v1/meta HTTP/1.1\r\nhost: x\r\nx-tf-device: aaa\r\n'
      'x-tf-ts: $ts\r\nx-tf-nonce: n1\r\nx-tf-auth: z\r\n'
      'content-length: 1000\r\n\r\nabc',
    );
    await socket.flush();
    // The peer sends nothing more. The server must give up on its own.
    await closed.future.timeout(
      const Duration(seconds: 5),
      onTimeout: () => fail('the server still holds the stalled connection'),
    );
  });
}

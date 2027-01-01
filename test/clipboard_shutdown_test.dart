import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:file_infra/services/clipboard_service.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('stop must finish when a WebSocket client stops reading', () async {
    final service = ClipboardService();
    await service.start(0);
    final socket = await Socket.connect('127.0.0.1', service.port!);
    final handshake = Completer<void>();
    final headers = StringBuffer();
    late StreamSubscription<List<int>> subscription;
    subscription = socket.listen((bytes) {
      headers.write(latin1.decode(bytes));
      if (!handshake.isCompleted && headers.toString().contains('\r\n\r\n')) {
        subscription.pause();
        handshake.complete();
      }
    });
    socket.write(
      'GET / HTTP/1.1\r\nHost: 127.0.0.1:${service.port}\r\n'
      'Upgrade: websocket\r\nConnection: Upgrade\r\n'
      'Sec-WebSocket-Key: dGhlIHNhbXBsZSBub25jZQ==\r\n'
      'Sec-WebSocket-Version: 13\r\n\r\n',
    );
    await socket.flush();
    await handshake.future.timeout(const Duration(seconds: 2));
    final text = 'x' * (1024 * 1024);
    // Fill the server's send queue while the raw client reads no more frames.
    for (var i = 0; i < 20; i++) {
      service.setText(text);
      await Future<void>.delayed(const Duration(milliseconds: 5));
    }
    final stopped = service.stop();
    try {
      // An old peer can still write while its output queue is being closed.
      final payload = utf8.encode(
        jsonEncode({'type': 'set', 'text': 'late old session'}),
      );
      const mask = [1, 2, 3, 4];
      socket.add([
        0x81,
        0x80 | payload.length,
        ...mask,
        for (var i = 0; i < payload.length; i++) payload[i] ^ mask[i % 4],
      ]);
      await socket.flush();
      await stopped.timeout(const Duration(seconds: 2));
      expect(service.isRunning, isFalse);
      expect(service.text, isNull);
      expect(service.port, isNull);
    } finally {
      socket.destroy();
      await subscription.cancel();
      await stopped.timeout(const Duration(seconds: 6));
    }
  });
}

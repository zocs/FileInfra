import 'dart:convert';
import 'dart:io';

import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('iOS native core transfers files and restarts three times', (
    tester,
  ) async {
    expect(Platform.isIOS, isTrue);
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: Center(child: Text('iOS native service verification')),
        ),
      ),
    );
    await tester.runAsync(() async {
      final documents = await getApplicationDocumentsDirectory();
      final parent = await Directory(
        '${documents.path}/fileinfra-verification',
      ).create(recursive: true);
      final root = await parent.createTemp('share-');
      final service = DufsService();
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 5);
      final probe = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      final port = probe.port;
      await probe.close();
      final config = ServerConfig(
        path: root.path,
        port: port,
        readonly: false,
        allowUpload: true,
        allowDelete: true,
        auth: 'verification:local-test',
      );
      final origin = 'http://127.0.0.1:$port';
      final authorization = 'Basic ${base64Encode(utf8.encode(config.auth!))}';
      Future<(int, String)> request(
        String url, {
        String method = 'GET',
        String? body,
        String? destination,
      }) async {
        final req = await client.openUrl(method, Uri.parse(url));
        req.headers.set(HttpHeaders.authorizationHeader, authorization);
        if (destination != null) {
          req.headers.set('Destination', '$origin$destination');
        }
        if (body != null) {
          req.write(body);
        }
        final res = await req.close().timeout(const Duration(seconds: 5));
        return (res.statusCode, await res.transform(utf8.decoder).join());
      }

      try {
        await File('${root.path}/hello.txt').writeAsString('native iOS FFI\n');
        for (var cycle = 0; cycle < 3; cycle++) {
          await service.startServer(config);
          expect(service.error, isNull);
          expect(service.isRunning, isTrue);
          expect(service.activePort, port);
          expect(await request('$origin/hello.txt'), (200, 'native iOS FFI\n'));
          expect(
            (await request(
              '$origin/put-$cycle.txt',
              method: 'PUT',
              body: 'uploaded $cycle\n',
            )).$1,
            lessThan(300),
          );
          expect(
            (await request(
              '$origin/put-$cycle.txt',
              method: 'MOVE',
              destination: '/moved-$cycle.txt',
            )).$1,
            lessThan(300),
          );
          expect(
            (await request(
              '$origin/moved-$cycle.txt',
              method: 'COPY',
              destination: '/copied-$cycle.txt',
            )).$1,
            lessThan(300),
          );
          expect(await request('$origin/copied-$cycle.txt'), (
            200,
            'uploaded $cycle\n',
          ));
          expect(
            (await request('$origin/copied-$cycle.txt', method: 'DELETE')).$1,
            lessThan(300),
          );
          final toolsPort = Uri.parse(service.clipboardUrl!).port;
          final tools = 'http://127.0.0.1:$toolsPort/api/clipboard';
          expect(
            (await request(
              tools,
              method: 'POST',
              body: 'clipboard cycle $cycle',
            )).$1,
            200,
          );
          expect(
            jsonDecode((await request(tools)).$2)['text'],
            'clipboard cycle $cycle',
          );
          await service.stopServer();
          expect(service.isRunning, isFalse);
          expect(service.clipboardUrl, isNull);
          final released = await ServerSocket.bind(
            InternetAddress.anyIPv4,
            port,
          );
          await released.close();
        }
        binding.reportData = {
          'nativeCore': 'static iOS FFI',
          'restartCycles': 3,
          'fileTransfers': 'GET/PUT/MOVE/COPY/DELETE',
          'toolsClipboard': 'POST/GET',
        };
      } finally {
        client.close(force: true);
        await service.stopServer();
        service.dispose();
        await root.delete(recursive: true);
      }
    });
  }, timeout: const Timeout(Duration(minutes: 2)));
}

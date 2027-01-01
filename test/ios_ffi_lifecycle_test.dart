import 'dart:async';
import 'dart:io';

import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/services/dufs_ffi.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class MissingCore extends DufsFfi {
  int loads = 0;
  @override
  void loadProcess() {
    loads++;
    throw ArgumentError('missing statically linked dufs_start');
  }

  @override
  void load(String path) => throw StateError('iOS must not extract a dylib');
}

class ArgumentRecordingCore extends DufsFfi {
  List<String>? arguments;
  @override
  bool get isLoaded => true;
  @override
  int start(List<String> args) {
    arguments = args;
    throw StateError('native startup reached');
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/path_provider');
  setUp(() => debugDefaultTargetPlatformOverride = TargetPlatform.iOS);
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test(
    'startup uses a snapshot of the selected path and permissions',
    () async {
      final root = await Directory.systemTemp.createTemp('fi-start-snapshot-');
      final requested = Completer<void>();
      final reply = Completer<String>();
      final core = ArgumentRecordingCore();
      final service = DufsService(ffi: core);
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) {
        requested.complete();
        return reply.future;
      });
      final probe = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
      final port = probe.port;
      await probe.close();
      final config = ServerConfig(
        path: root.path,
        port: port,
        readonly: false,
        allowSearch: true,
        auth: 'original:password',
      );
      try {
        final starting = service.startServer(config);
        await requested.future;
        config.path = '${root.path}/pending-share';
        config.applyReadonly();
        config.auth = 'pending:password';
        reply.complete(root.path);
        await starting;
        expect(core.arguments!.last, root.path);
        expect(core.arguments, contains('--allow-search'));
        expect(core.arguments, contains('original:password@/:rw'));
        expect(core.arguments, isNot(contains('pending:password@/:rw')));
      } finally {
        await service.stopServer();
        service.dispose();
        await root.delete(recursive: true);
      }
    },
  );

  test('unwritable transfer log does not block native startup', () async {
    final root = await Directory.systemTemp.createTemp('fi-ios-log-fallback-');
    final blocked = File('${root.path}/not-a-directory');
    await blocked.writeAsString('blocks cache directory creation');
    final core = ArgumentRecordingCore();
    final service = DufsService(ffi: core);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => blocked.path,
    );
    final probe = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final port = probe.port;
    await probe.close();
    try {
      await service.startServer(ServerConfig(path: root.path, port: port));
      expect(core.arguments, isNotNull);
      expect(core.arguments, isNot(contains('--log-file')));
      expect(service.error, contains('native startup reached'));
      expect(await blocked.readAsString(), 'blocks cache directory creation');
    } finally {
      await service.stopServer();
      service.dispose();
      await root.delete(recursive: true);
    }
  });

  test('missing static exports produce a retryable startup error', () async {
    final root = await Directory.systemTemp.createTemp('fi-ios-missing-core-');
    final core = MissingCore();
    final service = DufsService(ffi: core);
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      channel,
      (_) async => root.path,
    );
    final probe = await ServerSocket.bind(InternetAddress.anyIPv4, 0);
    final port = probe.port;
    await probe.close();
    try {
      for (var attempt = 1; attempt <= 2; attempt++) {
        await service.startServer(ServerConfig(path: root.path, port: port));
        expect(core.loads, attempt);
        expect(service.error, contains('missing statically linked dufs_start'));
        expect(service.isRunning, isFalse);
        expect(service.activePort, 0);
        expect(service.clipboardUrl, isNull);
        expect(core.isLoaded, isFalse);
      }
    } finally {
      await service.stopServer();
      service.dispose();
      await root.delete(recursive: true);
    }
  });

  for (final dispose in [false, true]) {
    test(
      '${dispose ? 'dispose' : 'stop'} while preparing iOS logs prevents native startup',
      () async {
        final root = await Directory.systemTemp.createTemp(
          'fi-ios-cancel-native-',
        );
        final requested = Completer<void>();
        final reply = Completer<String>();
        final core = MissingCore();
        final service = DufsService(ffi: core);
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (_) {
          requested.complete();
          return reply.future;
        });
        try {
          final starting = service.startServer(ServerConfig(path: root.path));
          await requested.future;
          if (dispose) {
            service.dispose();
          } else {
            await service.stopServer();
          }
          reply.complete(root.path);
          await starting;
          expect(core.loads, 0);
          expect(service.isRunning, isFalse);
          expect(service.activePort, 0);
          expect(service.error, isNull);
          expect(service.clipboardUrl, isNull);
        } finally {
          if (!dispose) {
            await service.stopServer();
            service.dispose();
          }
          await root.delete(recursive: true);
        }
      },
    );
  }
}

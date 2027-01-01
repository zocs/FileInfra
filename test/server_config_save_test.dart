import 'dart:async';
import 'dart:convert';

import 'package:file_infra/models/server_config.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.it_nomads.com/flutter_secure_storage');
  late Completer<void> firstWriteStarted;
  late Completer<void> releaseFirstWrite;
  late List<String> operations;
  String? storedAuth;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    firstWriteStarted = Completer<void>();
    releaseFirstWrite = Completer<void>();
    operations = [];
    storedAuth = null;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
      call,
    ) async {
      final args = call.arguments as Map;
      if (call.method == 'write') {
        final value = args['value'] as String;
        operations.add('write:$value');
        if (value == 'first:password') {
          firstWriteStarted.complete();
          await releaseFirstWrite.future;
        }
        storedAuth = value;
      } else if (call.method == 'delete') {
        operations.add('delete');
        storedAuth = null;
      } else {
        throw StateError('Unexpected storage call ${call.method}');
      }
      return null;
    });
  });
  tearDown(() {
    if (!releaseFirstWrite.isCompleted) releaseFirstWrite.complete();
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  test('disabling auth cannot be undone by an older pending save', () async {
    final config = ServerConfig(auth: 'first:password');
    final firstSave = config.save();
    await firstWriteStarted.future;
    config.auth = null;
    final disabledSave = config.save();
    await Future<void>.delayed(Duration.zero);
    final deletedBeforeOldWrite = operations.contains('delete');
    releaseFirstWrite.complete();
    await Future.wait([firstSave, disabledSave]);
    expect(deletedBeforeOldWrite, isFalse);
    expect(operations, ['write:first:password', 'delete']);
    expect(storedAuth, isNull);
  });

  test('each queued save captures its settings and credentials', () async {
    final config = ServerConfig(auth: 'first:password');
    final firstSave = config.save();
    await firstWriteStarted.future;
    config.auth = 'second:password';
    config.port = 6001;
    final secondSave = config.save();
    config.auth = 'last:password';
    config.port = 6002;
    final lastSave = config.save();
    releaseFirstWrite.complete();
    await Future.wait([firstSave, secondSave, lastSave]);
    expect(operations, [
      'write:first:password',
      'write:second:password',
      'write:last:password',
    ]);
    expect(storedAuth, 'last:password');
    final prefs = await SharedPreferences.getInstance();
    expect(
      (jsonDecode(prefs.getString('server_config')!) as Map)['port'],
      6002,
    );
  });
}

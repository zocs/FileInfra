import 'dart:io';
import 'package:integration_test/integration_test_driver_extended.dart';

Future<void> main() => integrationDriver(
  onScreenshot: (name, bytes, [args]) async {
    final parts = name.split('-');
    final directory = Directory('assets/screenshots/${parts.first}');
    await directory.create(recursive: true);
    await File(
      '${directory.path}/${parts.skip(1).join('-')}.png',
    ).writeAsBytes(bytes);
    return bytes.isNotEmpty;
  },
);

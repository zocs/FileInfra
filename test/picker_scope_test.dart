import 'dart:async';
import 'dart:io';

import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/pages/home_page.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class ControlledPicker extends FilePicker {
  final requested = Completer<void>();
  final reply = Completer<String?>();
  @override
  Future<String?> getDirectoryPath({
    String? dialogTitle,
    bool lockParentWindow = false,
    String? initialDirectory,
  }) {
    requested.complete();
    return reply.future;
  }
}

Widget app(ServerConfig config, DufsService service) =>
    ChangeNotifierProvider<DufsService>.value(
      value: service,
      child: MaterialApp(
        theme: ThemeData(platform: TargetPlatform.macOS),
        home: HomePage(
          config: config,
          themeMode: ThemeMode.light,
          onThemeModeChanged: (_) {},
          onColorChanged: (_) {},
          onLanguageChanged: (_) {},
        ),
      ),
    );

Future<void> chooseFolder(WidgetTester tester) async {
  final button = tester.widget<FilledButton>(
    find.widgetWithText(FilledButton, 'Folder'),
  );
  final result = Function.apply(button.onPressed!, const []);
  if (result is Future) await result;
}

void main() {
  late FilePicker previous;
  setUp(() {
    try {
      previous = FilePicker.platform;
    } catch (_) {
      previous = FilePickerIO();
    }
  });
  tearDown(() => FilePicker.platform = previous);
  // Linux invokes an external native chooser before file_picker. These cases
  // exercise the callback used on Apple and Windows, without opening dialogs.
  final skip = Platform.isLinux;

  for (final kind in ['deleted folder', 'file', 'empty cancellation']) {
    testWidgets('picker $kind never broadens the previous share', (
      tester,
    ) async {
      late Directory root;
      late Directory oldShare;
      late String selected;
      await tester.runAsync(() async {
        root = await Directory.systemTemp.createTemp('fi-picker-scope-');
        oldShare = await Directory('${root.path}/old-share').create();
        if (kind == 'deleted folder') {
          final gone = await Directory('${root.path}/gone').create();
          selected = gone.path;
          await gone.delete();
        } else if (kind == 'file') {
          selected = '${root.path}/picked.txt';
          await File(selected).writeAsString('only this file was selected');
        } else {
          selected = '';
        }
      });
      final config = ServerConfig(path: oldShare.path, language: 'en');
      final service = DufsService();
      final picker = ControlledPicker()..reply.complete(selected);
      FilePicker.platform = picker;
      try {
        await tester.pumpWidget(app(config, service));
        await tester.pumpAndSettle();
        await tester.runAsync(() => chooseFolder(tester));
        await tester.pumpAndSettle();
        expect(config.path, oldShare.path);
        expect(config.shareSingleFile, isFalse);
        expect(
          find.text(
            'The selected folder is unavailable. Please choose another folder.',
          ),
          kind == 'empty cancellation' ? findsNothing : findsOneWidget,
        );
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        service.dispose();
        await tester.runAsync(() => root.delete(recursive: true));
      }
    }, skip: skip);
  }

  testWidgets('a picker result after page disposal cannot change the share', (
    tester,
  ) async {
    final root = (await tester.runAsync(
      () => Directory.systemTemp.createTemp('fi-picker-disposed-'),
    ))!;
    final config = ServerConfig(path: '/previous-share', language: 'en');
    final service = DufsService();
    final picker = ControlledPicker();
    FilePicker.platform = picker;
    try {
      await tester.pumpWidget(app(config, service));
      await tester.pumpAndSettle();
      late Future<void> choosing;
      await tester.runAsync(() async {
        choosing = chooseFolder(tester);
        await picker.requested.future;
      });
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.runAsync(() async {
        picker.reply.complete(root.path);
        await choosing;
      });
      expect(config.path, '/previous-share');
      expect(tester.takeException(), isNull);
    } finally {
      service.dispose();
      await tester.runAsync(() => root.delete(recursive: true));
    }
  }, skip: skip);
}

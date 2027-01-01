import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:file_infra/constants.dart';
import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/models/transfer_log.dart';
import 'package:file_infra/pages/home_page.dart';
import 'package:file_infra/pages/log_page.dart';
import 'package:file_infra/pages/settings_page.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:window_manager/window_manager.dart';

class _StoppingService extends DufsService {
  final List<String> events;
  final pendingStop = Completer<void>();
  _StoppingService(this.events);

  @override
  bool get isRunning => true;

  @override
  Future<void> stopServer() {
    events.add('stop');
    // Pause before process exit so the real close flow can be inspected.
    return pendingStop.future;
  }
}

class _SavingConfig extends ServerConfig {
  final List<String> events;
  _SavingConfig(this.events) : super(language: 'en');

  @override
  Future<void> save() async {
    await super.save();
    events.add('saved');
  }
}

class _LogService extends DufsService {
  final String root;
  _LogService(this.root);

  @override
  String? get activePath => root;

  @override
  List<TransferLog> get transferLogs => [
    TransferLog(
      time: DateTime(2027),
      method: 'GET',
      path: '/a.txt',
      status: 200,
    ),
  ];
}

Widget _home(ServerConfig config, DufsService service) =>
    ChangeNotifierProvider<DufsService>.value(
      value: service,
      child: MaterialApp(
        home: HomePage(
          config: config,
          themeMode: ThemeMode.light,
          onThemeModeChanged: (_) {},
          onColorChanged: (_) {},
          onLanguageChanged: (_) {},
        ),
      ),
    );

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const secureStorage = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      secureStorage,
      (_) async => null,
    );
  });
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      secureStorage,
      null,
    );
  });

  testWidgets('about and licenses use the same copyright attribution', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SettingsPage(
            config: ServerConfig(language: 'en'),
            onConfigChanged: () {},
            themeMode: ThemeMode.light,
            onThemeModeChanged: (_) {},
            onColorChanged: (_) {},
            onLanguageChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text(kCopyright), findsOneWidget);
    await tester.ensureVisible(find.text('Licenses'));
    await tester.tap(find.text('Licenses'));
    await tester.pumpAndSettle();
    expect(find.text('$kCopyright\nMIT License'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  for (final label in ['Allow Search', 'Allow Folder Download']) {
    testWidgets('$label works from the default readonly preset', (
      tester,
    ) async {
      final config = ServerConfig(language: 'en');
      final service = DufsService();
      await tester.pumpWidget(_home(config, service));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Custom Permissions'));
      await tester.tap(find.text('Custom Permissions'));
      await tester.pumpAndSettle();
      final control = find.widgetWithText(SwitchListTile, label);
      await tester.ensureVisible(control);
      await tester.tap(control);
      await tester.pumpAndSettle();
      expect(config.readonly, isFalse);
      expect(config.validatePermissions('en'), isNull);
      expect(
        label == 'Allow Search' ? config.allowSearch : config.allowArchive,
        isTrue,
      );
      expect(config.allowUpload, isFalse);
      expect(config.allowDelete, isFalse);
      await tester.pumpWidget(const SizedBox.shrink());
      service.dispose();
    });
  }

  testWidgets('remember exit preference before stopping or exiting', (
    tester,
  ) async {
    final events = <String>[];
    final config = _SavingConfig(events);
    final service = _StoppingService(events);
    await tester.pumpWidget(_home(config, service));
    await tester.pumpAndSettle();
    final listener = tester.state(find.byType(HomePage)) as WindowListener;
    listener.onWindowClose();
    await tester.pumpAndSettle();
    await tester.tap(find.text("Don't ask again"));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exit'));
    for (var i = 0; i < 10 && events.length < 2; i++) {
      await tester.pump();
    }
    expect(events, ['saved', 'stop']);
    final prefs = await SharedPreferences.getInstance();
    final stored = jsonDecode(prefs.getString('server_config')!) as Map;
    expect(stored['closeAction'], 'exit');
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });

  for (final pendingFileExists in [false, true]) {
    testWidgets(
      'log opens the active share after directory edits (same name: $pendingFileExists)',
      (tester) async {
        final root = (await tester.runAsync(
          () => Directory.systemTemp.createTemp('fi-log-active-'),
        ))!;
        final active = File('${root.path}/active/a.txt');
        final pending = Directory('${root.path}/pending');
        await tester.runAsync(() async {
          await active.parent.create();
          await active.writeAsString('transferred content');
          await pending.create();
          if (pendingFileExists) {
            await File(
              '${pending.path}/a.txt',
            ).writeAsString('different content');
          }
        });
        final config = ServerConfig(path: pending.path, language: 'en');
        final service = _LogService(active.parent.path);
        String? opened;
        try {
          await tester.pumpWidget(
            ChangeNotifierProvider<DufsService>.value(
              value: service,
              child: MaterialApp(
                home: Scaffold(
                  body: LogPage(
                    config: config,
                    openFile: (path) async {
                      opened = path;
                      return null;
                    },
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          await tester.tap(find.text('a.txt'));
          await tester.pumpAndSettle();
          expect(opened, active.resolveSymbolicLinksSync());
          expect(find.text('File no longer exists'), findsNothing);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          service.dispose();
          await tester.runAsync(() => root.delete(recursive: true));
        }
      },
    );
  }
}

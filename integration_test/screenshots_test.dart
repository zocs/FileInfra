import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:file_infra/app.dart';
import 'package:file_infra/l10n/app_localizations.dart';
import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/services/dufs_service.dart';

void main() {
  final binding = IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('capture current English and Chinese app screens', (
    tester,
  ) async {
    await tester.runAsync(() async {
      appVersion = (await PackageInfo.fromPlatform()).version;
      final documents = await getApplicationDocumentsDirectory();
      final output = await Directory(
        '${documents.path}/Screenshots',
      ).create(recursive: true);
      final demo = await Directory(
        '${documents.path}/FileInfra Demo',
      ).create(recursive: true);
      await File(
        '${demo.path}/Welcome.txt',
      ).writeAsString('Shared directly over your local network.');
      await File(
        '${demo.path}/Project notes.txt',
      ).writeAsString('FileInfra demo share');
      await File(
        '${demo.path}/Sample.bin',
      ).writeAsBytes(List.generate(4096, (i) => i % 256));
      Future<void> capture(String name) async {
        await tester.pumpAndSettle();
        final bytes = await binding.takeScreenshot(name);
        expect(bytes, isNotEmpty);
        await File('${output.path}/$name.png').writeAsBytes(bytes);
      }

      for (final language in ['en', 'zh']) {
        final service = DufsService();
        final config = ServerConfig(
          path: demo.path,
          port: 5010,
          readonly: false,
          allowUpload: true,
          allowSearch: true,
          allowArchive: true,
          language: language,
          setupDone: true,
          colorScheme: 'teal',
        );
        final l10n = AppLocalizations(language);
        await tester.pumpWidget(
          ChangeNotifierProvider<DufsService>.value(
            value: service,
            child: App(
              config: config,
              themeMode: ThemeMode.light,
              colorScheme: 'teal',
              language: language,
              setupDone: true,
              onThemeModeChanged: (_) {},
              onColorChanged: (_) {},
              onLanguageChanged: (_) {},
              onSetupDone: () {},
            ),
          ),
        );
        await tester.pumpAndSettle();
        try {
          await service.startServer(config);
          expect(service.error, isNull);
          expect(service.isRunning, isTrue);
          await capture('$language-home');
          final addresses = find.byIcon(Icons.lan);
          await tester.ensureVisible(addresses);
          await tester.tap(addresses);
          await tester.pumpAndSettle();
          final qr = find.byTooltip(l10n.t('home.qrCode'));
          expect(qr, findsWidgets);
          if (qr.evaluate().isNotEmpty) {
            await tester.ensureVisible(qr.last);
            await tester.tap(qr.last);
            await capture('$language-qr');
            await tester.tapAt(const Offset(15, 120));
            await tester.pumpAndSettle();
          }
          await tester.tap(find.text(l10n.t('nav.settings')).last);
          await capture('$language-settings');
        } finally {
          await service.stopServer();
          await tester.pumpWidget(const SizedBox.shrink());
          service.dispose();
        }
      }
      binding.reportData ??= {};
      binding.reportData!.addAll({
        'screenshotsDirectory': output.path,
        'languages': ['en', 'zh'],
        'source': 'real iOS simulator, foreground server running',
      });
    });
  }, timeout: const Timeout(Duration(minutes: 3)));
}

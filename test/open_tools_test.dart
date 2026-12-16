import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/pages/home_page.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class RunningTools extends DufsService {
  String? address;
  RunningTools(this.address);
  @override
  bool get isRunning => true;
  @override
  String? get serverUrl => 'http://127.0.0.1:5010';
  @override
  String? get clipboardUrl => address;
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('plugins.flutter.io/url_launcher');
  tearDown(() {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, null);
  });

  Future<void> show(WidgetTester tester, RunningTools service) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<DufsService>.value(
        value: service,
        child: MaterialApp(
          home: HomePage(
            config: ServerConfig(language: 'en'),
            themeMode: ThemeMode.light,
            onThemeModeChanged: (_) {},
            onColorChanged: (_) {},
            onLanguageChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  for (final address in [
    'http://192.168.1.10:7011',
    'http://[fe80::1234:5678:9abc:def0]:7010',
  ]) {
    testWidgets('open tools sends the actual address externally: $address', (
      tester,
    ) async {
      final calls = <MethodCall>[];
      binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
        call,
      ) async {
        calls.add(call);
        return true;
      });
      final service = RunningTools(address);
      try {
        await show(tester, service);
        final button = find.byKey(const ValueKey('open-tools-page'));
        expect(find.byTooltip('Open tools page'), findsOneWidget);
        expect(tester.getSize(button).width, greaterThanOrEqualTo(48));
        expect(tester.getSize(button).height, greaterThanOrEqualTo(48));
        await tester.ensureVisible(button);
        await tester.tap(button);
        await tester.pumpAndSettle();
        expect(calls.length, 1);
        expect(calls.single.method, 'launch');
        expect(calls.single.arguments['url'], address);
        expect(calls.single.arguments['useWebView'], isFalse);
        expect(calls.single.arguments['useSafariVC'], isFalse);
        expect(tester.takeException(), isNull);
      } finally {
        await tester.pumpWidget(const SizedBox.shrink());
        service.dispose();
      }
    });
  }

  for (final throwsError in [false, true]) {
    testWidgets(
      'browser ${throwsError ? 'exception' : 'rejection'} shows retry guidance',
      (tester) async {
        binding.defaultBinaryMessenger.setMockMethodCallHandler(channel, (
          _,
        ) async {
          if (throwsError) throw PlatformException(code: 'launch_failed');
          return false;
        });
        final service = RunningTools('http://127.0.0.1:7010');
        try {
          await show(tester, service);
          final button = find.byKey(const ValueKey('open-tools-page'));
          await tester.ensureVisible(button);
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(
            find.text(
              'Could not open the browser. Copy the tools address to open it manually.',
            ),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        } finally {
          await tester.pumpWidget(const SizedBox.shrink());
          service.dispose();
        }
      },
    );
  }

  testWidgets('no tools address has no open button', (tester) async {
    final service = RunningTools(null);
    try {
      await show(tester, service);
      expect(find.byKey(const ValueKey('open-tools-page')), findsNothing);
    } finally {
      await tester.pumpWidget(const SizedBox.shrink());
      service.dispose();
    }
  });
}

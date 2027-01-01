import 'dart:async';

import 'package:file_infra/models/server_config.dart';
import 'package:file_infra/pages/home_page.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _GatedConfig extends ServerConfig {
  final gate = Completer<void>();
  int saves = 0;
  _GatedConfig({super.auth = 'user:pass'}) : super(language: 'en');

  @override
  Future<void> save() {
    saves++;
    return gate.future;
  }
}

class _CapturingService extends DufsService {
  final starts = <ServerConfig>[];
  @override
  Future<void> startServer(ServerConfig config) async => starts.add(config);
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
  testWidgets('enabling auth with empty fields refuses to start', (
    tester,
  ) async {
    final config = _GatedConfig(auth: null)..gate.complete();
    final service = _CapturingService();
    await tester.pumpWidget(_home(config, service));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced Options'));
    await tester.tap(find.text('Advanced Options'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Enable Auth'));
    await tester.tap(find.text('Enable Auth'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Server'));
    await tester.tap(find.text('Start Server'));
    await tester.pumpAndSettle();
    expect(service.starts, isEmpty);
    expect(
      find.text(
        'Please enter username and password before starting the server',
      ),
      findsOneWidget,
    );
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });

  for (final auth in ['user:', ':pass', '  :  ']) {
    testWidgets('incomplete saved auth cannot start anonymously: $auth', (
      tester,
    ) async {
      final config = _GatedConfig(auth: auth)..gate.complete();
      final service = _CapturingService();
      await tester.pumpWidget(_home(config, service));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Start Server'));
      await tester.tap(find.text('Start Server'));
      await tester.pumpAndSettle();
      expect(service.starts, isEmpty);
      expect(
        find.text(
          'Please enter username and password before starting the server',
        ),
        findsOneWidget,
      );
      await tester.pumpWidget(const SizedBox.shrink());
      service.dispose();
    });
  }

  testWidgets('editing credentials during save cannot remove startup auth', (
    tester,
  ) async {
    final config = _GatedConfig()..path = '/original-share';
    final service = _CapturingService();
    await tester.pumpWidget(_home(config, service));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Advanced Options'));
    await tester.tap(find.text('Advanced Options'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Start Server'));
    await tester.tap(find.text('Start Server'));
    await tester.pump();
    expect(config.saves, 1);
    expect(service.starts, isEmpty);
    final password = find.byWidgetPredicate(
      (widget) =>
          widget is TextField && widget.decoration?.labelText == 'Password',
    );
    await tester.ensureVisible(password);
    await tester.enterText(password, '');
    await tester.pump();
    expect(config.auth, isNull);
    config.path = '/pending-share';
    config.gate.complete();
    await tester.pumpAndSettle();
    expect(service.starts.single.auth, 'user:pass');
    expect(service.starts.single.path, '/original-share');
    expect(identical(service.starts.single, config), isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    service.dispose();
  });
}

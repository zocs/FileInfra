import 'package:file_infra/pages/home_page.dart';
import 'package:file_infra/services/dufs_service.dart';
import 'package:file_infra/models/server_config.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

class _RunningService extends DufsService {
  int requests = 0;
  String address = 'http://192.168.1.10:5000';

  @override
  bool get isRunning => true;
  @override
  String? get serverUrl => address;
  @override
  int get totalRequests => requests;

  void recordRequest() {
    requests++;
    notifyListeners();
  }

  void changeAddress() {
    address = 'http://192.168.1.20:5000';
    notifyListeners();
  }
}

void main() {
  testWidgets('request stats update without rebuilding the home page or QR', (
    tester,
  ) async {
    final service = _RunningService();
    await tester.pumpWidget(
      ChangeNotifierProvider<DufsService>.value(
        value: service,
        child: MaterialApp(
          home: HomePage(
            config: ServerConfig(language: 'en'),
            themeMode: ThemeMode.system,
            onThemeModeChanged: (_) {},
            onColorChanged: (_) {},
            onLanguageChanged: (_) {},
          ),
        ),
      ),
    );
    await tester.pump();
    final previous = debugOnRebuildDirtyWidget;
    var homeBuilds = 0;
    var qrBuilds = 0;
    debugOnRebuildDirtyWidget = (element, builtOnce) {
      previous?.call(element, builtOnce);
      if (element.widget is HomePage) homeBuilds++;
      if (element.widget is QrImageView) qrBuilds++;
    };
    addTearDown(() async {
      debugOnRebuildDirtyWidget = previous;
      await tester.pumpWidget(const SizedBox.shrink());
      service.dispose();
    });
    final elapsed = Stopwatch()..start();
    for (var i = 0; i < 20; i++) {
      service.recordRequest();
      await tester.pump();
    }
    elapsed.stop();
    debugPrint(
      '20 stats updates: ${elapsed.elapsedMicroseconds} us; '
      'home=$homeBuilds QR=$qrBuilds',
    );
    expect(find.text('20'), findsOneWidget);
    expect(
      homeBuilds,
      0,
      reason: 'stats must not invalidate unrelated controls',
    );
    expect(qrBuilds, 0, reason: 'the QR address did not change');

    service.changeAddress();
    await tester.pump();
    expect(find.text('http://192.168.1.20:5000'), findsOneWidget);
    expect(qrBuilds, greaterThan(0));
  });
}

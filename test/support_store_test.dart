import 'dart:async';
import 'package:file_infra/services/support_store.dart';
import 'package:file_infra/widgets/support_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class TestStore extends SupportStore {
  int requests = 0;
  final completion = Completer<String>();
  bool empty = false;
  @override
  Future<List<CoffeeProduct>> products() async => empty
      ? []
      : [const CoffeeProduct('cc.merr.fileinfra.coffee.small', r'US$0.99')];
  @override
  Future<String> purchase(CoffeeProduct product) {
    requests++;
    return completion.future;
  }
}

void main() {
  final binding = TestWidgetsFlutterBinding.ensureInitialized();
  tearDown(
    () => binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SupportStore.channel,
      null,
    ),
  );
  test('catalog uses Apple prices and filters unknown products', () async {
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SupportStore.channel,
      (call) async => [
        {'id': 'cc.merr.fileinfra.coffee.small', 'price': '€1,19'},
        {'id': 'unknown', 'price': r'$9'},
        {'id': 'cc.merr.fileinfra.coffee.large', 'price': 42},
      ],
    );
    final products = await SupportStore().products();
    expect(products.length, 1);
    expect(products.single.price, '€1,19');
  });
  test(
    'unknown transaction status never becomes a successful purchase',
    () async {
      binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SupportStore.channel,
        (_) async => 'unverified',
      );
      expect(
        SupportStore().purchase(
          const CoffeeProduct('cc.merr.fileinfra.coffee.small', 'price'),
        ),
        throwsA(isA<PlatformException>()),
      );
    },
  );
  test('unknown product cannot reach the native purchase API', () async {
    var calls = 0;
    binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SupportStore.channel,
      (_) async {
        calls++;
        return 'purchased';
      },
    );
    await expectLater(
      SupportStore().purchase(const CoffeeProduct('unknown', 'price')),
      throwsArgumentError,
    );
    expect(calls, 0);
  });
  for (final outcome in ['purchased', 'cancelled', 'pending', 'error']) {
    testWidgets('$outcome purchase keeps controls and status consistent', (
      tester,
    ) async {
      final store = TestStore();
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showDialog<void>(
                  context: context,
                  barrierDismissible: false,
                  builder: (_) => SupportDialog(language: 'en', store: store),
                ),
                child: const Text('Open'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      final purchase = find.text(r'Small coffee · US$0.99');
      await tester.tap(purchase);
      await tester.pump();
      await tester.tap(purchase);
      expect(store.requests, 1);
      expect(
        tester
            .widget<TextButton>(find.widgetWithText(TextButton, 'Close'))
            .onPressed,
        isNull,
      );
      if (outcome == 'error') {
        store.completion.completeError(
          PlatformException(code: 'cancelled_or_failed'),
        );
      } else {
        store.completion.complete(outcome);
      }
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Thank you for your support!'),
        outcome == 'purchased' ? findsOneWidget : findsNothing,
      );
      if (outcome == 'pending') {
        expect(
          find.text('Waiting for Apple approval. Please do not pay again.'),
          findsOneWidget,
        );
        expect(
          tester.widget<OutlinedButton>(find.byType(OutlinedButton)).onPressed,
          isNull,
        );
      }
      if (outcome == 'error') {
        expect(
          find.text('The purchase did not complete. Please try again.'),
          findsOneWidget,
        );
      }
      await tester.tap(find.text('Close'));
      await tester.pumpAndSettle();
      expect(find.byType(SupportDialog), findsNothing);
    });
  }
  testWidgets('empty catalog offers retry without a fake price', (
    tester,
  ) async {
    final store = TestStore()..empty = true;
    await tester.pumpWidget(
      MaterialApp(
        home: SupportDialog(language: 'zh', store: store),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('暂时无法获取 App Store 商品，请稍后重试。'), findsOneWidget);
    expect(find.byType(OutlinedButton), findsNothing);
    store.empty = false;
    await tester.tap(find.text('重试'));
    await tester.pumpAndSettle();
    expect(find.text(r'小杯咖啡 · US$0.99'), findsOneWidget);
  });
}

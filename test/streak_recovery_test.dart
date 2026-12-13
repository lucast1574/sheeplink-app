import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:sheeplink/data/services/streak_store.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/views/streak_recovery.dart';
import 'package:sheeplink/ui/features/community/views/devotional_fields.dart';
import 'fake_repository.dart';
import 'app_test.dart' show capture;

class _Store extends Fake implements StreakStore {
  final events = StreamController<PurchaseDetails>();
  RecoveryOffer? current = const RecoveryPrice(
    3,
    'token',
    '2026-12-09',
    '2026-12-11',
  );
  int purchases = 0;
  @override
  Stream<PurchaseDetails> get updates => events.stream;
  @override
  Future<void> resume() async {}
  @override
  Future<RecoveryOffer?> offer() async => current;
  @override
  Future<ProductDetails?> product() async => ProductDetails(
    id: 'streak_recovery',
    title: 'Recuperar racha',
    description: '',
    price: r'US$3.00',
    rawPrice: 3,
    currencyCode: 'USD',
  );
  @override
  Future<bool> buy(ProductDetails product, RecoveryPrice price) async {
    purchases++;
    events.add(
      PurchaseDetails(
        productID: product.id,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'test',
        ),
        transactionDate: null,
        status: PurchaseStatus.purchased,
      ),
    );
    return true;
  }

  @override
  Future<void> redeem(PurchaseDetails purchase) async {
    current = PendingEntry(3, DateTime(2026, 12, 9));
  }

  @override
  Future<void> restart(RecoveryPrice price) async {
    current = null;
  }
}

void main() {
  for (final width in [402, 1024]) {
    testWidgets(
      'One purchase or a free restart preserves the draft at $width',
      (tester) async {
        tester.view.physicalSize = Size(width.toDouble(), 874);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final font = FontLoader('Figtree')
          ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
        await font.load();
        final store = _Store();
        final reading = TextEditingController();
        final reflection = TextEditingController();
        final key = GlobalKey();
        addTearDown(store.events.close);
        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.light,
            home: RepaintBoundary(
              key: key,
              child: Scaffold(
                body: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      StreakRecovery(
                        store: store,
                        repository: FakeRepository(),
                        refresh: () async {},
                      ),
                      Text(
                        'Mi devocional de hoy',
                        style: AppTheme.light.textTheme.titleLarge,
                      ),
                      const SizedBox(height: 16),
                      DevotionalFields(
                        reading: reading,
                        reflection: reflection,
                        enabled: true,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Pendientes · 3'), findsOneWidget);
        if (const bool.fromEnvironment('CAPTURE_RECOVERY')) {
          await capture(
            tester,
            key,
            'recovery-$width',
            pixelRatio: width == 402 ? 3 : 1,
          );
        }
        await tester.enterText(find.byType(TextField).first, 'Salmos');
        await tester.enterText(find.byType(TextField).last, 'Mi borrador');
        if (width == 402) {
          await tester.tap(find.textContaining(r'US$3.00'));
          await tester.pumpAndSettle();
          expect(store.purchases, 1);
          await tester.tap(find.text('Completar devocional'));
          await tester.pumpAndSettle();
          expect(find.text('2026-12-09'), findsOneWidget);
          await tester.tap(find.text('Cancelar'));
        } else {
          await tester.tap(find.text('Empezar de cero'));
          await tester.pumpAndSettle();
          expect(store.purchases, 0);
          expect(find.text('Empezar de cero'), findsNothing);
        }
        expect(reading.text, 'Salmos');
        expect(reflection.text, 'Mi borrador');
      },
    );
  }
}

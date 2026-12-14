import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:sheeplink/data/services/streak_store.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/views/daily_journal.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'package:sheeplink/domain/models/devotional_journal.dart';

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
  bool available = true;
  PurchaseStatus? result = PurchaseStatus.purchased;
  String productId = 'streak_recovery';
  @override
  Stream<PurchaseDetails> get updates => events.stream.where(isStreakUpdate);
  @override
  Future<void> resume() async {}
  @override
  Future<RecoveryOffer?> offer() async => current;
  @override
  Future<ProductDetails?> product() async => !available
      ? null
      : ProductDetails(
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
    if (result != null) emit(result!);
    return true;
  }

  void emit(PurchaseStatus status) {
    events.add(
      PurchaseDetails(
        productID: productId,
        verificationData: PurchaseVerificationData(
          localVerificationData: '',
          serverVerificationData: '',
          source: 'test',
        ),
        transactionDate: null,
        status: status,
      ),
    );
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

class _Journal extends FakeRepository {
  @override
  Future<void> saveDevotional(
    DevotionalJournal journal,
    String reading,
    String reflection,
  ) async {
    if (failSave) throw StateError('offline');
  }
}

void main() {
  final buy = find.text('Recuperar mi racha');
  final price = find.textContaining(r'US$3.00');
  final start = find.text('Empezar de cero gratis');
  final save = find.text('Guardar devocional');
  late _Store store;
  late _Journal journal;
  late GlobalKey key;

  Future<void> mount(WidgetTester tester, int width) async {
    tester.view.physicalSize = Size(width.toDouble(), 874);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final font = FontLoader('Figtree')
      ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
    await font.load();
    store = _Store();
    journal = _Journal();
    key = GlobalKey();
    addTearDown(store.events.close);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: MaterialApp(
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light,
          home: Scaffold(
            body: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 600),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: DailyJournal(
                    model: CommunityViewModel(journal),
                    store: store,
                    now: () => DateTime.utc(2026, 12, 12, 14),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(price, findsNothing);
    expect(find.textContaining("· 3"), findsOneWidget);
  }

  Future<void> tap(WidgetTester tester, Finder target) async {
    await tester.ensureVisible(target);
    await tester.tap(target);
    await tester.pumpAndSettle();
  }

  Future<void> purchase(WidgetTester tester) async {
    final before = store.purchases;
    await tap(tester, buy);
    expect(store.purchases, before);
    await tap(tester, price);
  }

  for (final (lang, label, title, width) in [
    ('es', 'Recuperar mi racha', 'Retoma tu racha', 402),
    ('en', 'Restore my streak', 'Restore your streak', 320),
    ('pt', 'Recuperar minha sequência', 'Retome sua sequência', 390),
    ('es', 'Recuperar mi racha', 'Retoma tu racha', 1024),
  ]) {
    testWidgets('Review localized recovery without buying $lang $width', (
      tester,
    ) async {
      tester.platformDispatcher.localesTestValue = [Locale(lang)];
      await mount(tester, width);
      await tester.enterText(find.byType(TextField).last, 'Mi borrador');
      await tap(tester, find.text(label));
      expect(find.text(title), findsOneWidget);
      expect(price, findsOneWidget);
      if (const bool.fromEnvironment('CAPTURE_RECOVERY')) {
        await capture(tester, key, 'restore-$lang-$width', pixelRatio: 1);
      }
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(price, findsNothing);
      expect(store.purchases, 0);
      expect(find.text('Mi borrador'), findsOneWidget);
    });
  }

  for (final width in [402, 1024]) {
    testWidgets('Restart only takes effect after a successful save at $width', (
      tester,
    ) async {
      await mount(tester, width);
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
      await tap(tester, start);
      expect(
        find.byKey(const ValueKey('app-sheet-drag-handle')),
        findsOneWidget,
      );
      if (const bool.fromEnvironment('CAPTURE_RECOVERY')) {
        await capture(tester, key, 'confirm-$width', pixelRatio: 1);
      }
      await tap(tester, find.text('Cancelar'));
      expect(start, findsOneWidget);
      await tap(tester, start);
      await tap(tester, find.widgetWithText(FilledButton, 'Empezar de cero'));
      expect(start, findsNothing);
      expect(store.current, isA<RecoveryPrice>());
      expect(
        tester.getTopLeft(buy).dy,
        greaterThan(tester.getBottomLeft(save).dy),
      );
      if (const bool.fromEnvironment('CAPTURE_RECOVERY')) {
        await capture(tester, key, 'compact-$width', pixelRatio: 1);
      }
      expect(find.textContaining('Aún puedes recuperar'), findsOneWidget);
      await tap(tester, save);
      expect(
        find.byKey(const ValueKey('app-sheet-drag-handle')),
        findsOneWidget,
      );
      if (const bool.fromEnvironment('CAPTURE_RECOVERY')) {
        await capture(tester, key, 'save-confirm-$width', pixelRatio: 1);
      }
      await tap(tester, find.text('Volver a editar'));
      expect(find.text('Mi borrador'), findsOneWidget);
      expect(store.current, isA<RecoveryPrice>());
      journal.failSave = true;
      await tap(tester, save);
      expect(find.textContaining('Top 10'), findsOneWidget);
      await tap(tester, find.text('Guardar e iniciar racha'));
      expect(store.current, isA<RecoveryPrice>());
      expect(buy, findsOneWidget);
      expect(find.text('Salmos'), findsOneWidget);
      expect(find.text('Mi borrador'), findsOneWidget);
      journal.failSave = false;
      await tap(tester, save);
      expect(find.textContaining('Top 10'), findsOneWidget);
      await tap(tester, find.text('Guardar e iniciar racha'));
      expect(store.current, isNull);
      expect(buy, findsNothing);
      expect(store.purchases, 0);
      expect(find.text('1 día de racha'), findsOneWidget);
    });
  }

  testWidgets('Missing price does not trigger checkout or prevent a retry', (
    tester,
  ) async {
    await mount(tester, 402);
    store.available = false;
    await tap(tester, buy);
    expect(find.textContaining('aún no está disponible'), findsOneWidget);
    await tap(tester, find.text('Ahora no'));
    expect(store.purchases, 0);
    store.available = true;
    await purchase(tester);
    expect(store.purchases, 1);
  });

  testWidgets('An expired offer cannot start checkout', (tester) async {
    await mount(tester, 402);
    await tap(tester, buy);
    store.current = null;
    await tap(tester, price);
    expect(store.purchases, 0);
    expect(buy, findsNothing);
  });

  testWidgets('Cancel without a product ID, retry from the draft and recover', (
    tester,
  ) async {
    await mount(tester, 402);
    store.productId = '';
    store.result = PurchaseStatus.canceled;
    await purchase(tester);
    expect(buy, findsOneWidget);
    expect(find.textContaining('No pudimos'), findsNothing);
    await tap(tester, start);
    await tap(tester, find.widgetWithText(FilledButton, 'Empezar de cero'));
    await tester.enterText(find.byType(TextField).first, 'Salmos');
    store.productId = 'streak_recovery';
    store.result = PurchaseStatus.purchased;
    await purchase(tester);
    expect(store.purchases, 2);
    await tap(tester, find.text('Completar devocional'));
    expect(find.text('2026-12-09'), findsOneWidget);
    await tap(tester, find.text('Cancelar'));
    expect(find.text('Salmos'), findsOneWidget);
  });

  testWidgets(
    'Missing callback unlocks checkout and late purchases still redeem',
    (tester) async {
      await mount(tester, 402);
      store.result = null;
      await purchase(tester);
      store.productId = '';
      store.emit(PurchaseStatus.purchased);
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      expect(buy, findsOneWidget);
      store.productId = 'streak_recovery';
      store.emit(PurchaseStatus.purchased);
      await tester.pumpAndSettle();
      expect(find.text('Completar devocional'), findsOneWidget);
    },
  );

  testWidgets('Pending checkout blocks a second purchase until cancellation', (
    tester,
  ) async {
    await mount(tester, 402);
    store.result = PurchaseStatus.pending;
    await purchase(tester);
    expect(find.text('Pago pendiente de aprobación'), findsOneWidget);
    expect(
      tester
          .widget<TextButton>(
            find.widgetWithText(TextButton, 'Empezar de cero gratis'),
          )
          .onPressed,
      isNull,
    );
    store.productId = '';
    store.emit(PurchaseStatus.canceled);
    await tester.pumpAndSettle();
    expect(buy, findsOneWidget);
    store.result = PurchaseStatus.error;
    await purchase(tester);
    expect(find.textContaining('No pudimos'), findsOneWidget);
    expect(buy, findsOneWidget);
  });
}

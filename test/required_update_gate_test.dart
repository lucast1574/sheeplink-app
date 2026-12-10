import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/app/required_update_gate.dart';
import 'package:sheeplink/data/services/store_updates.dart';

class TestStore extends StoreUpdates {
  TestStore() : super(TargetPlatform.android);

  bool? needsUpdate = true;
  bool storeOpens = true;
  int opens = 0;

  @override
  Future<bool?> updateRequired() async => needsUpdate;

  @override
  Future<bool> openUpdate() async {
    opens++;
    return storeOpens;
  }
}

void main() {
  testWidgets(
    'confirmed update continues to block after store exit and failed check',
    (tester) async {
      final store = TestStore();
      var appTaps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: RequiredUpdateGate(
            store: store,
            child: Scaffold(
              body: TextButton(
                onPressed: () => appTaps++,
                child: const Text('App content'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final update = find.text('Actualizar ahora');
      expect(update, findsOneWidget);
      expect(find.text('App content'), findsNothing);

      store.needsUpdate = null;
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(store.opens, 1);
      expect(update, findsOneWidget);

      store.storeOpens = false;
      await tester.tap(update);
      await tester.pumpAndSettle();
      expect(find.textContaining('No se pudo abrir la tienda'), findsOneWidget);
      expect(appTaps, 0);

      store.needsUpdate = false;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(update, findsNothing);
      await tester.tap(find.text('App content'));
      expect(appTaps, 1);
    },
  );

  testWidgets('startup without a confirmed update leaves the app usable', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: RequiredUpdateGate(
          store: TestStore()..needsUpdate = null,
          child: const Text('App content'),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('App content'), findsOneWidget);
    expect(find.text('Actualizar ahora'), findsNothing);
  });
}

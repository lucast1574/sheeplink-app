import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/data/repositories/devotional_progress_api.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/streak_recovery_link.dart';

void main() {
  testWidgets('opens the web recovery page without creating a checkout', (
    tester,
  ) async {
    tester.binding.platformDispatcher.localesTestValue = const [Locale('es')];
    addTearDown(tester.binding.platformDispatcher.clearLocalesTestValue);
    FlutterSecureStorage.setMockInitialValues({});
    var paid = false;
    final methods = <String>[];
    final paths = <String>{};
    final transport = Dio(BaseOptions(baseUrl: 'https://fixture.test/api'));
    transport.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          paths.add(request.path);
          methods.add(request.method);
          handler.resolve(
            Response(
              requestOptions: request,
              data: {'available': !paid, 'paid': paid},
            ),
          );
        },
      ),
    );
    final launches = <MethodCall>[];
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      launches.add(call);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final api = DevotionalProgressApi(ApiClient(transport: transport));
    var returns = 0;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StreakRecoveryLink(api: api, onReturn: () => returns++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final recover = find.widgetWithText(OutlinedButton, 'Recuperar mi racha');
    expect(recover, findsOneWidget);
    expect(find.textContaining('USD'), findsNothing);
    expect(methods, ['GET']);

    await tester.tap(recover);
    await tester.pumpAndSettle();
    expect(methods, ['GET']);
    expect(launches.single.method, 'launch');
    expect(
      launches.single.arguments['url'],
      'https://fixture.test/devocionales?panel=mine#recuperar-racha',
    );
    expect(launches.single.arguments['useWebView'], isFalse);

    paid = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(returns, 1);
    expect(paths, {'/personal/devotionals/streak/recovery'});
    expect(methods, ['GET', 'GET']);
    expect(recover, findsNothing);
  });
}

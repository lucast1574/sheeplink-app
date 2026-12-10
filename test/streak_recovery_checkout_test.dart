import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sheeplink/data/repositories/devotional_progress_api.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/streak_recovery_card.dart';

void main() {
  testWidgets('uses the eligible date and opens Stripe in the system browser', (
    tester,
  ) async {
    await initializeDateFormatting('es');
    FlutterSecureStorage.setMockInitialValues({});
    var paid = false;
    final checkouts = <Object?>[];
    final paths = <String>{};
    final transport = Dio(BaseOptions(baseUrl: 'https://fixture.test/api'));
    transport.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          paths.add(request.path);
          if (request.method == 'POST') checkouts.add(request.data);
          handler.resolve(
            Response(
              requestOptions: request,
              data: request.method == 'POST'
                  ? {'url': 'https://checkout.stripe.com/c/pay/cs_test_example'}
                  : {
                      'day': '2026-12-09',
                      'available': !paid,
                      'paid': paid,
                      'amount': 300,
                      'currency': 'usd',
                    },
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
          body: StreakRecoveryCard(api: api, onReturn: () => returns++),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final pay = find.byType(FilledButton);
    expect(pay, findsOneWidget);
    expect(find.textContaining(RegExp(r'3[.,]00')), findsOneWidget);
    expect(checkouts, isEmpty);

    await tester.tap(pay);
    await tester.pumpAndSettle();
    expect(checkouts, [
      {'day': '2026-12-09'},
    ]);
    expect(launches.single.method, 'launch');
    expect(
      launches.single.arguments['url'],
      'https://checkout.stripe.com/c/pay/cs_test_example',
    );
    expect(launches.single.arguments['useWebView'], isFalse);

    paid = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(returns, 1);
    expect(paths, {'/personal/devotionals/streak/recovery'});
    expect(pay, findsNothing);
  });
}

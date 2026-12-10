import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/data/services/notification_service.dart';

import 'fake_repository.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('iOS requests alerts, badges and sound only on activation', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);
    IOSFlutterLocalNotificationsPlugin.registerWith();
    FlutterSecureStorage.setMockInitialValues({});
    final calls = <MethodCall>[];
    var granted = false;
    const channel = MethodChannel('dexterous.com/flutter/local_notifications');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(channel, (call) async {
      calls.add(call);
      return switch (call.method) {
        'initialize' => true,
        'requestPermissions' => granted,
        'checkPermissions' => {'isEnabled': granted},
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final notices = NotificationService(FakeRepository());
    addTearDown(notices.dispose);
    await notices.initialize();
    final initialize = calls.singleWhere((call) => call.method == 'initialize');
    for (final key in ['Alert', 'Badge', 'Sound']) {
      expect(initialize.arguments['request${key}Permission'], isFalse);
    }
    expect(calls.any((call) => call.method == 'requestPermissions'), isFalse);

    await notices.enable([], 'America/Lima');
    final request = calls.singleWhere(
      (call) => call.method == 'requestPermissions',
    );
    for (final key in ['alert', 'badge', 'sound']) {
      expect(request.arguments[key], isTrue);
    }
    expect(notices.enabled, isFalse);
    expect(calls.any((call) => call.method == 'zonedSchedule'), isFalse);

    granted = true;
    await notices.enable([], 'America/Lima');
    expect(notices.enabled, isTrue);
    expect(calls.any((call) => call.method == 'zonedSchedule'), isTrue);

    granted = false;
    await notices.refreshPermission();
    expect(notices.enabled, isFalse);
  });
}

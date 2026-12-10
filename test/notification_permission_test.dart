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
        'openAppNotificationSettings' => true,
        _ => null,
      };
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final repo = FakeRepository();
    final notices = NotificationService(repo);
    addTearDown(notices.dispose);
    await notices.initialize();
    final initialize = calls.singleWhere((call) => call.method == 'initialize');
    for (final key in ['Alert', 'Badge', 'Sound']) {
      expect(initialize.arguments['request${key}Permission'], isFalse);
    }
    expect(calls.any((call) => call.method == 'requestPermissions'), isFalse);
    expect(calls.any((call) => call.method == 'checkPermissions'), isTrue);

    await notices.enable([], 'America/Lima');
    final request = calls.singleWhere(
      (call) => call.method == 'requestPermissions',
    );
    for (final key in ['alert', 'badge', 'sound']) {
      expect(request.arguments[key], isTrue);
    }
    expect(notices.enabled, isFalse);
    expect(calls.any((call) => call.method == 'zonedSchedule'), isFalse);

    final reopened = NotificationService(repo);
    addTearDown(reopened.dispose);
    await reopened.initialize();
    expect(reopened.enabled, isFalse);
    await reopened.enable([], 'America/Lima');
    expect(
      calls.where((call) => call.method == 'requestPermissions'),
      hasLength(1),
    );
    expect(
      calls.where((call) => call.method == 'openAppNotificationSettings'),
      hasLength(1),
    );

    granted = true;
    expect(await reopened.refreshPermission(), isTrue);
    expect(reopened.enabled, isTrue);
    await reopened.synchronize([], 'America/Lima');
    expect(calls.any((call) => call.method == 'zonedSchedule'), isTrue);

    final alreadyGranted = NotificationService(repo);
    addTearDown(alreadyGranted.dispose);
    await alreadyGranted.initialize();
    expect(alreadyGranted.enabled, isTrue);

    granted = false;
    await alreadyGranted.refreshPermission();
    expect(alreadyGranted.enabled, isFalse);
  });
}

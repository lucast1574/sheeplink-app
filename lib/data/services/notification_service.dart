import '../../l10n/locale.dart';
import 'dart:async';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import '../../domain/models/community.dart';
import '../../domain/models/personal_profile.dart';
import '../../domain/models/reminder_plan.dart';
import '../repositories/community_repository.dart';

@pragma('vm:entry-point')
Future<void> firebaseBackgroundMessage(RemoteMessage message) async {
  await Firebase.initializeApp();
}

class NotificationService extends ChangeNotifier {
  NotificationService(this.repository);
  final CommunityRepository repository;
  final _plugin = FlutterLocalNotificationsPlugin();
  final _storage = const FlutterSecureStorage();
  static final channel = AndroidNotificationChannel(
    'sheeplink_care',
    tr("Mi comunidad"),
    description: tr("Cumpleaños y avisos de tu comunidad"),
    importance: Importance.high,
  );
  bool available = false, enabled = false;
  bool birthdaysEnabled = true, serviceEnabled = true;
  bool devotionalEnabled = false, encouragementEnabled = false;
  String? status;
  String? _token;
  int _syncGeneration = 0;
  Future<void> _pendingSync = Future.value();
  StreamSubscription<String>? _refresh;
  StreamSubscription<RemoteMessage>? _foreground, _opened;
  final ValueNotifier<String?> destination = ValueNotifier(null);
  Future<void> initialize() async {
    if (kIsWeb) return;
    tzdata.initializeTimeZones();
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('ic_notification'),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
      onDidReceiveNotificationResponse: (response) =>
          destination.value = response.payload,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.createNotificationChannel(channel);
    final launch = await _plugin.getNotificationAppLaunchDetails();
    if (launch?.didNotificationLaunchApp ?? false) {
      destination.value = launch?.notificationResponse?.payload;
    }
    try {
      await Firebase.initializeApp();
      FirebaseMessaging.onBackgroundMessage(firebaseBackgroundMessage);
      available = true;
      _foreground = FirebaseMessaging.onMessage.listen((message) async {
        final notification = message.notification;
        if (!enabled || notification == null) return;
        await _plugin.show(
          id: message.messageId.hashCode & 0x7fffffff,
          title: notification.title,
          body: notification.body,
          notificationDetails: _details,
          payload: 'today',
        );
      });
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(
        (_) => destination.value = 'today',
      );
      if (await FirebaseMessaging.instance.getInitialMessage() != null) {
        destination.value = 'today';
      }
    } catch (_) {
      status = tr("Los avisos push no están disponibles en este dispositivo.");
    }
    enabled = await _storage.read(key: 'sheeplink.notifications') == 'true';
    birthdaysEnabled =
        await _storage.read(key: 'sheeplink.reminders.birthdays') != 'false';
    serviceEnabled =
        await _storage.read(key: 'sheeplink.reminders.service') != 'false';
    devotionalEnabled =
        await _storage.read(key: 'sheeplink.reminders.devotional') == 'true';
    encouragementEnabled =
        await _storage.read(key: 'sheeplink.reminders.encouragement') == 'true';
    notifyListeners();
  }

  static final _details = NotificationDetails(
    android: AndroidNotificationDetails(
      'sheeplink_care',
      tr("Mi comunidad"),
      channelDescription: tr("Cumpleaños y avisos de tu comunidad"),
      importance: Importance.high,
      priority: Priority.high,
      icon: 'ic_notification',
      visibility: NotificationVisibility.private,
    ),
    iOS: DarwinNotificationDetails(presentAlert: true, presentSound: true),
  );
  Future<void> enable(
    List<Member> members,
    String timezone, {
    List<ServiceAssignment> assignments = const [],
  }) async {
    try {
      if (available) {
        final settings = await FirebaseMessaging.instance.requestPermission();
        if (settings.authorizationStatus != AuthorizationStatus.authorized &&
            settings.authorizationStatus != AuthorizationStatus.provisional) {
          status = tr(
            "Permiso denegado. Puedes habilitarlo en los ajustes del teléfono.",
          );
          notifyListeners();
          return;
        }
      } else {
        final granted = await _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >()
            ?.requestNotificationsPermission();
        final appleGranted = await _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >()
            ?.requestPermissions(alert: true, badge: true, sound: true);
        if (granted == false || appleGranted == false) {
          status = tr(
            "Permite las notificaciones en los ajustes del teléfono.",
          );
          notifyListeners();
          return;
        }
      }
      await markPromptSeen();
      enabled = true;
      await _storage.write(key: 'sheeplink.notifications', value: 'true');
      await synchronize(members, timezone, assignments: assignments);
    } catch (_) {
      status = tr("No pudimos activar todos los avisos. Inténtalo de nuevo.");
    }
    notifyListeners();
  }

  Future<void> synchronize(
    List<Member> members,
    String timezone, {
    List<ServiceAssignment> assignments = const [],
  }) {
    final generation = ++_syncGeneration;
    final task = _pendingSync.then((_) async {
      if (!enabled || generation != _syncGeneration) return;
      await _synchronize(members, timezone, assignments);
    });
    _pendingSync = task;
    return task;
  }

  Future<void> _synchronize(
    List<Member> members,
    String timezone,
    List<ServiceAssignment> assignments,
  ) async {
    if (!enabled) return;
    try {
      await scheduleReminders(members, timezone, assignments);
      if (available) {
        await _refresh?.cancel();
        final registered = Completer<String>();
        _refresh = FirebaseMessaging.instance.onRegistered.listen(
          (installationId) async {
            _token = installationId;
            if (!registered.isCompleted) {
              registered.complete(installationId);
            } else if (enabled) {
              try {
                await repository.registerDevice(installationId);
              } catch (_) {
                status = tr("Abre Perfil para sincronizar los avisos.");
                notifyListeners();
              }
            }
          },
          onError: (Object error) {
            if (!registered.isCompleted) registered.completeError(error);
          },
        );
        await FirebaseMessaging.instance.setAutoInitEnabled(true);
        await _waitForApplePushRegistration();
        await FirebaseMessaging.instance.register();
        final installationId = await registered.future.timeout(
          const Duration(seconds: 25),
        );
        await repository.registerDevice(installationId);
      }
      status = available
          ? tr(
              "Notificaciones activadas y dispositivo sincronizado. Recordatorios actualizados.",
            )
          : tr(
              "Recordatorios locales actualizados. Los avisos del servidor no están disponibles en este dispositivo.",
            );
    } catch (_) {
      status = tr(
        "No pudimos completar la sincronización de los avisos. Reintenta desde Perfil.",
      );
    }
    notifyListeners();
  }

  Future<void> _waitForApplePushRegistration() async {
    if (defaultTargetPlatform != TargetPlatform.iOS &&
        defaultTargetPlatform != TargetPlatform.macOS) {
      return;
    }
    // APNs registration can finish after the permission dialog closes.
    // Firebase cannot register an Apple installation until its APNs token exists.
    for (var attempt = 0; attempt < 40; attempt++) {
      if (!enabled) throw StateError(tr("Notifications were disabled."));
      final token = await FirebaseMessaging.instance.getAPNSToken();
      if (token != null && token.isNotEmpty) return;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
    throw StateError('APNs registration did not complete. Retry from Profile.');
  }

  Future<bool> shouldOffer() async =>
      !enabled &&
      await _storage.read(key: 'sheeplink.notifications.prompted.v2') != 'true';
  Future<void> markPromptSeen() =>
      _storage.write(key: 'sheeplink.notifications.prompted.v2', value: 'true');
  Future<void> preferences({
    bool? birthdays,
    bool? service,
    bool? devotional,
    bool? encouragement,
    required List<Member> members,
    required String timezone,
    required List<ServiceAssignment> assignments,
  }) async {
    if (birthdays != null) {
      birthdaysEnabled = birthdays;
      await _storage.write(
        key: 'sheeplink.reminders.birthdays',
        value: '$birthdays',
      );
    }
    if (service != null) {
      serviceEnabled = service;
      await _storage.write(
        key: 'sheeplink.reminders.service',
        value: '$service',
      );
    }
    if (devotional != null) {
      devotionalEnabled = devotional;
      await _storage.write(
        key: 'sheeplink.reminders.devotional',
        value: '$devotional',
      );
    }
    if (encouragement != null) {
      encouragementEnabled = encouragement;
      await _storage.write(
        key: 'sheeplink.reminders.encouragement',
        value: '$encouragement',
      );
    }
    await synchronize(members, timezone, assignments: assignments);
    notifyListeners();
  }

  Future<void> scheduleReminders(
    List<Member> members,
    String timezone,
    List<ServiceAssignment> assignments,
  ) async {
    final planned = reminderPlan(
      members: members,
      assignments: assignments,
      birthdayTimezone: timezone,
      now: DateTime.now(),
      birthdays: birthdaysEnabled,
      service: serviceEnabled,
      devotional: devotionalEnabled,
      encouragement: encouragementEnabled,
    );
    await _plugin.cancelAll();
    for (var index = 0; index < planned.length; index++) {
      final reminder = planned[index];
      await _plugin.zonedSchedule(
        id: 1000 + index,
        title: reminder.title,
        body: reminder.body,
        scheduledDate: reminder.when,
        notificationDetails: _details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        payload: reminder.destination,
        matchDateTimeComponents: reminder.daily
            ? DateTimeComponents.time
            : null,
      );
    }
  }

  Future<void> disable() async {
    enabled = false;
    ++_syncGeneration;
    await _storage.delete(key: 'sheeplink.notifications');
    await _plugin.cancelAll();
    await _refresh?.cancel();
    _refresh = null;
    final token = _token;
    _token = null;
    await Future.wait([
      if (token != null)
        repository
            .revokeDevice(token)
            .timeout(const Duration(seconds: 2))
            .catchError((Object _) {}),
      if (available)
        (() async {
          await FirebaseMessaging.instance.setAutoInitEnabled(false);
          await FirebaseMessaging.instance.unregister();
        })().timeout(const Duration(seconds: 2)).catchError((Object _) {}),
    ]);
    status = tr("Avisos desactivados.");
    notifyListeners();
  }

  @override
  void dispose() {
    _refresh?.cancel();
    _foreground?.cancel();
    _opened?.cancel();
    destination.dispose();
    super.dispose();
  }
}

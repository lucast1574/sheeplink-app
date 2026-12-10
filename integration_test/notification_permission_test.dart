import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/intl.dart';
import 'package:sheeplink/data/services/notification_service.dart';
import 'package:sheeplink/domain/models/community.dart';
import 'package:sheeplink/domain/models/personal_profile.dart';
import 'package:sheeplink/l10n/generated/app_localizations.dart';
import 'package:sheeplink/l10n/locale.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'package:sheeplink/ui/features/profile/views/profile_view.dart';
import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../test/fake_repository.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('Profile activates all notices after the native permission', (
    tester,
  ) async {
    // Reset the OS permission first. Respond to the system dialog from the device.
    const grant = bool.fromEnvironment(
      'ALLOW_NOTIFICATIONS',
      defaultValue: true,
    );
    tzdata.initializeTimeZones();
    final tomorrow = tz.TZDateTime.now(
      tz.getLocation('America/Lima'),
    ).add(const Duration(days: 1));
    final repository = FakeRepository()
      ..addedMembers.add(
        Member(
          id: 'birthday',
          name: 'Cumpleaños de prueba',
          birthday: DateTime(2000, tomorrow.month, tomorrow.day),
        ),
      )
      ..profile = PersonalProfile(
        assignments: [
          ServiceAssignment(
            id: 'shift',
            date: DateFormat('yyyy-MM-dd').format(tomorrow),
            time: '12:00',
            ministry: 'Alabanza',
            role: 'Voz',
            confirmation: 'CONFIRMED',
            blocked: false,
          ),
        ],
      );
    final model = CommunityViewModel(repository);
    final notices = NotificationService(repository);
    addTearDown(model.dispose);
    addTearDown(notices.dispose);
    await model.restore();
    await notices.initialize();
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ProfileView(model: model, notifications: notices),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    final activate = find.text(tr('Activar notificaciones'));
    expect(find.byType(Switch), findsNothing);
    expect(notices.enabled, isFalse);
    await tester.ensureVisible(activate);
    await tester.pumpAndSettle();
    await tester.tap(activate);
    await tester.pump();
    final deadline = DateTime.now().add(const Duration(seconds: 90));
    while (notices.enabled == false &&
        notices.status == null &&
        DateTime.now().isBefore(deadline)) {
      await tester.pump(const Duration(milliseconds: 250));
    }
    await tester.pumpAndSettle();
    expect(notices.enabled, grant);
    if (grant) {
      final plugin = FlutterLocalNotificationsPlugin();
      bool allScheduled(List<PendingNotificationRequest> pending) =>
          pending.any((notice) => notice.payload == 'birthdays') &&
          pending.any((notice) => notice.payload == 'service') &&
          pending.any((notice) => notice.title == tr('Un momento con Dios')) &&
          pending.any((notice) => notice.title == tr('Un mensaje de ánimo'));
      var pending = await plugin.pendingNotificationRequests();
      while (!allScheduled(pending) && DateTime.now().isBefore(deadline)) {
        await tester.pump(const Duration(milliseconds: 250));
        pending = await plugin.pendingNotificationRequests();
      }
      expect(allScheduled(pending), isTrue);
      expect(find.text(tr('Notificaciones activadas')), findsOneWidget);
    } else {
      expect(
        find.text(
          tr(
            'Permiso denegado. Puedes habilitarlo en los ajustes del teléfono.',
          ),
        ),
        findsOneWidget,
      );
      expect(
        await FlutterLocalNotificationsPlugin().pendingNotificationRequests(),
        isEmpty,
      );
    }
  });
}

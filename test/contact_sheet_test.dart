import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/app/sheeplink_app.dart';
import 'package:sheeplink/data/repositories/community_repository.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/domain/models/personal_profile.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'app_test.dart' show TestNotifications, capture;
import 'fake_repository.dart';

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await (FontLoader(
      'Figtree',
    )..addFont(rootBundle.load('assets/fonts/Figtree.ttf'))).load();
  });
  test(
    'only changed fields are sent to the authenticated personal endpoint',
    () async {
      final client = ApiClient();
      final requests = <Object?>[];
      client.dio.interceptors
        ..clear()
        ..add(
          InterceptorsWrapper(
            onRequest: (r, h) {
              expect(r.path, '/personal/profile');
              expect(r.method, 'PATCH');
              requests.add(r.data);
              h.resolve(Response(requestOptions: r, data: {}));
            },
          ),
        );
      final repo = ApiCommunityRepository(client);
      await repo.updateContact(phone: '+51 999 111 222');
      await repo.updateContact(birthday: '2000-02-29');
      await repo.updateContact(phone: '', birthday: '');
      expect(requests, [
        {'phone': '+51 999 111 222'},
        {'birthday': '2000-02-29'},
        {'phone': '', 'birthday': ''},
      ]);
    },
  );
  for (final width in [320, 390, 1024]) {
    testWidgets('edit phone and clear birthday in profile at $width', (
      tester,
    ) async {
      tester.view.physicalSize = Size(width.toDouble(), 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final repo = FakeRepository()
        ..profile = PersonalProfile(
          phone: '987654321',
          birthday: DateTime.utc(2000, 2, 29),
        );
      final model = CommunityViewModel(repo);
      await model.restore();
      final notifications = TestNotifications(repo);
      final key = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: key,
          child: SheeplinkApp(model: model, notifications: notifications),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tap(Finder target) async {
        await tester.ensureVisible(target);
        await tester.tap(target);
        await tester.pumpAndSettle();
      }

      await tap(find.text('Perfil'));
      await capture(tester, key, 'my-profile-$width', pixelRatio: 1);
      await tap(find.text('Editar mis datos'));
      final field = find.byType(TextFormField);
      expect(find.text('987654321'), findsOneWidget);
      await capture(tester, key, 'edit-contact-$width', pixelRatio: 1);
      await tester.enterText(field, '123');
      await tester.pumpAndSettle();
      await tap(find.text('Guardar cambios'));
      expect(find.text('Escribe un teléfono válido'), findsOneWidget);
      await tester.enterText(field, '+51 999 111 222');
      await tester.pumpAndSettle();
      await tap(find.byTooltip('Quitar cumpleaños'));
      await tap(find.text('Guardar cambios'));
      expect(model.personal.phone, '+51 999 111 222');
      expect(model.personal.birthday, isNull);
      expect(find.textContaining('+51 999 111 222'), findsOneWidget);
      await tap(find.text('Editar mis datos'));
      await tap(find.text('Elegir cumpleaños'));
      expect(find.byType(DatePickerDialog), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tap(find.text('Cancelar'));
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      notifications.dispose();
      model.dispose();
    });
  }
}

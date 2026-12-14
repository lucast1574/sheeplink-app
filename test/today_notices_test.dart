import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sheeplink/app/sheeplink_app.dart';
import 'package:sheeplink/data/repositories/community_repository.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/domain/models/community.dart';
import 'package:sheeplink/domain/models/devotional_journal.dart';
import 'package:sheeplink/domain/models/personal_profile.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'package:sheeplink/ui/features/community/views/service_section.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'app_test.dart' show TestNotifications, capture;

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting('es');
    await (FontLoader(
      'Figtree',
    )..addFont(rootBundle.load('assets/fonts/Figtree.ttf'))).load();
  });
  for (final width in [390, 1024]) {
    testWidgets(
      'Hoy, servicio informativo y avisos sin ajustes individuales a $width',
      (tester) async {
        tester.view.physicalSize = Size(width.toDouble(), 844);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final client = ApiClient();
        final day = DateTime.now().toUtc().subtract(const Duration(hours: 5));
        final dates = [
          for (var i = 1; i <= 14; i++)
            devotionalDateKey(day.subtract(Duration(days: i))),
        ];
        client.dio.interceptors
          ..clear()
          ..add(
            InterceptorsWrapper(
              onRequest: (request, handler) {
                final data = switch (request.path) {
                  '/personal' => {'hasPrivateJournal': true},
                  '/personal/devotionals' => {
                    'history': [
                      for (final date in dates)
                        {
                          'date': date,
                          'completed': true,
                          'reading': 'Salmo 23',
                        },
                    ],
                  },
                  _ => throw StateError(request.path),
                };
                handler.resolve(Response(requestOptions: request, data: data));
              },
            ),
          );
        final repo = ApiCommunityRepository(client);
        final model = CommunityViewModel(repo)
          ..restoring = false
          ..session = const Session(
            id: 'lucia',
            name: 'Lucía Torres',
            churchName: 'Iglesia Vida',
            email: 'lucia@example.test',
            permissions: {'messages'},
          )
          ..personal = PersonalProfile(
            assignments: [
              ServiceAssignment(
                id: 'a',
                shiftId: 's',
                date: devotionalDateKey(day.add(const Duration(days: 7))),
                time: '09:00',
                ministry: 'Bienvenida',
                role: 'Recepción',
                confirmation: 'CONFIRMED',
                blocked: false,
              ),
            ],
          );
        final notifications = TestNotifications(repo);
        final key = GlobalKey();
        await tester.pumpWidget(
          RepaintBoundary(
            key: key,
            child: SheeplinkApp(model: model, notifications: notifications),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('14 días de racha'), findsOneWidget);
        expect(find.text('Bienvenida'), findsOneWidget);
        expect(
          find.descendant(
            of: find.byType(ServiceSection),
            matching: find.byWidgetPredicate(
              (widget) => widget is ButtonStyleButton,
            ),
          ),
          findsNothing,
        );
        await capture(tester, key, 'hoy-$width', pixelRatio: 1);
        notifications.destination.value = 'service';
        await tester.pumpAndSettle();
        expect(find.text('Bienvenida').hitTestable(), findsOneWidget);
        await capture(tester, key, 'servicio-$width', pixelRatio: 1);
        expect(find.text('Recordatorio'), findsNothing);
        await tester.tap(find.byTooltip('Mensajes y avisos'));
        await tester.pumpAndSettle();
        expect(find.byType(SwitchListTile), findsNothing);
        expect(
          find.byKey(const ValueKey('app-sheet-drag-handle')),
          findsOneWidget,
        );
        await capture(tester, key, 'avisos-$width', pixelRatio: 1);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.byTooltip('Mi historial'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Mi historial'));
        await tester.pumpAndSettle();
        expect(find.text('Salmo 23'), findsWidgets);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        notifications.dispose();
        model.dispose();
      },
    );
  }
}

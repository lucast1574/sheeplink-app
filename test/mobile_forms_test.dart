import 'package:sheeplink/domain/models/personal_profile.dart';
import 'package:sheeplink/ui/core/widgets/person_picker.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sheeplink/data/repositories/community_repository.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/domain/models/community.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'package:sheeplink/ui/features/community/views/cell_planner.dart';
import 'package:sheeplink/ui/features/community/views/planner_activity_tile.dart';
import 'package:sheeplink/ui/features/community/views/daily_journal.dart';
import 'package:sheeplink/app/sheeplink_app.dart';
import 'package:sheeplink/ui/features/community/views/course_cover.dart';
import 'package:sheeplink/ui/features/community/views/attendance_person_card.dart';
import 'app_test.dart' show capture, TestNotifications;

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting('es');
    await (FontLoader(
      'Figtree',
    )..addFont(rootBundle.load('assets/fonts/Figtree.ttf'))).load();
  });
  test('grouped church services do not become personal assignments', () {
    final profile = PersonalProfile.fromJson({
      'calendar': [
        {
          'id': 'church-services-2026-12-13',
          'kind': 'CHURCH_EVENT',
          'date': '2026-12-13',
          'time': '08:00',
          'services': [
            {'ministry': 'Culto de la mañana', 'time': '08:00'},
            {'ministry': 'Culto de la tarde', 'time': '19:00'},
          ],
        },
        {
          'id': 'assignment',
          'shiftId': 'shift',
          'date': '2026-12-13',
          'time': '08:00',
          'ministry': 'Bienvenida',
        },
        {'kind': 'COURSE', 'courseId': 'course', 'date': '2026-12-13'},
      ],
    });

    expect(profile.assignments.single.shiftId, 'shift');
    expect(profile.classesFor('course'), ['2026-12-13']);
  });

  testWidgets(
    'planner title remains editable, saves and does not overlap date',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? saved;
      Map<String, dynamic>? habitual;
      String? copied;
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(SystemChannels.platform, (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(SystemChannels.platform, null),
      );
      final client = ApiClient();
      client.dio.interceptors.clear();
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            if (request.method == 'PUT') {
              final body = Map<String, dynamic>.from(request.data);
              if (request.path.endsWith('/planner-settings')) {
                habitual = body;
                handler.resolve(
                  Response(
                    requestOptions: request,
                    data: {
                      'activities': body['activities'],
                      'version': (body['version'] as int) + 1,
                    },
                  ),
                );
                return;
              }
              saved = body;
            }
            handler.resolve(
              Response(
                requestOptions: request,
                data: {
                  'plannerSettings': {
                    'activities': [
                      for (final name in [
                        'Bienvenida',
                        'Alabanza',
                        'Palabra',
                        'Oración',
                      ])
                        {'key': name, 'title': name, 'minutes': 10},
                    ],
                    'options': [
                      for (final name in [
                        'Bienvenida',
                        'Alabanza',
                        'Palabra',
                        'Oración',
                        'Rompehielo',
                        'Dinámica 1',
                        'Dinámica 2',
                        'Despedida',
                      ])
                        {'key': name, 'title': name, 'minutes': 10},
                    ],
                    'version': 0,
                  },
                  'members': [
                    {'name': 'Ana · Prueba', '_id': 'member'},
                  ],
                  'plan': {
                    'title': saved?['title'] ?? 'Un encuentro para compartir',
                    'version': 2,
                    'items':
                        saved?['items'] ??
                        [
                          for (final name in [
                            'Bienvenida',
                            'Alabanza',
                            'Palabra',
                            'Oración',
                          ])
                            {'key': name, 'title': name, 'minutes': 10},
                        ],
                  },
                },
              ),
            );
          },
        ),
      );
      final model = CommunityViewModel(ApiCommunityRepository(client))
        ..session = const Session(
          id: 'user',
          name: 'Lucas',
          email: 'test@example.test',
          churchName: 'Prueba',
          permissions: {'planner.write'},
        )
        ..cell = const Cell(
          id: 'cell',
          name: 'Célula de pruebas',
          timezone: 'America/Lima',
        )
        ..date = DateTime(2026, 11, 10);
      final key = GlobalKey();
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: RepaintBoundary(
              key: key,
              child: SingleChildScrollView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.all(20),
                child: CellPlanner(model: model),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final input = find.byKey(const ValueKey('meeting-title'));
      final assignments = find.byType(PlannerActivityTile);
      expect(
        tester.getTopLeft(find.text('Guardar plan')).dy -
            tester.getBottomLeft(assignments.last).dy,
        greaterThanOrEqualTo(32),
      );
      expect(tester.widget<TextField>(input).readOnly, isFalse);
      expect(
        tester.getBottomLeft(find.textContaining('martes')).dy + 16,
        lessThan(tester.getTopLeft(input).dy),
      );
      await tester.enterText(input, 'La esperanza de esta semana');
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.ensureVisible(find.text('Elegir actividades habituales'));
      await tester.tap(find.text('Elegir actividades habituales'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Alabanza'));
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Rompehielo'));
      await tester.ensureVisible(
        find.widgetWithText(CheckboxListTile, 'Despedida'),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(CheckboxListTile, 'Despedida'));
      await tester.tap(find.text('Aplicar selección'));
      await tester.pumpAndSettle();
      Future<void> press(String text) async {
        final target = find.text(text).hitTestable();
        if (target.evaluate().isEmpty) {
          await tester.ensureVisible(find.text(text).first);
        }
        await tester.pumpAndSettle();
        await tester.tap(target.first);
        await tester.pumpAndSettle();
      }

      await press('Bienvenida');
      await tester.tap(find.byType(PersonPicker));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      await tester.tap(find.text('Ana · Prueba'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsNothing);
      final description = find.byKey(const ValueKey('planner-activity-notes'));
      await tester.ensureVisible(description);
      await tester.enterText(
        description,
        'Dar la bienvenida y presentar a los visitantes.',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.showKeyboard(description);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Duración'));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      await tester.showKeyboard(description);
      await tester.pumpAndSettle();
      await tester.drag(find.byType(ListView).first, const Offset(0, -110));
      await tester.pumpAndSettle();
      expect(tester.testTextInput.isVisible, isFalse);
      await press('Guardar actividad');

      await press('Rompehielo');
      await tester.enterText(
        description,
        'Una pregunta para conocernos mejor.',
      );
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      await press('Guardar actividad');

      Future<void> addActivity(String name, {bool recurrent = false}) async {
        await press('Añadir actividad');
        await tester.enterText(
          find.byKey(const ValueKey('planner-activity-name')),
          name,
        );
        await tester.enterText(
          find.byKey(const ValueKey('planner-activity-minutes')),
          '0',
        );
        await press('Añadir al plan');
        expect(
          find.text('La duración debe estar entre 1 y 480 minutos.'),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('planner-activity-minutes')),
          '15',
        );
        await tester.testTextInput.receiveAction(TextInputAction.done);
        await tester.pumpAndSettle();
        if (recurrent) await press('También en actividades habituales');
        await press('Añadir al plan');
      }

      await addActivity('Oración en parejas', recurrent: true);
      await addActivity('Lectura en equipo');
      expect(habitual, isNull);
      await press('Compartir');
      expect(find.text('Vista previa del mensaje'), findsOneWidget);
      expect(find.text('Ana · Prueba'), findsNothing);
      await press('Copiar texto');
      expect(copied, contains('Oración en parejas · 15 min'));
      expect(copied, isNot(contains('Ana · Prueba')));
      await press('Incluir nombres de responsables');
      await press('Copiar texto');
      expect(copied, contains('Ana · Prueba'));
      expect(copied, isNot(contains('Dar la bienvenida')));
      expect(copied, isNot(contains('Alabanza')));
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await press('Guardar plan');
      final recurring = habitual?['activities'] as List?;
      expect(
        recurring
            ?.where((item) => item['title'] == 'Oración en parejas')
            .single['minutes'],
        15,
      );
      expect(
        recurring?.any((item) => item['title'] == 'Lectura en equipo'),
        isFalse,
      );
      expect(saved?['title'], 'La esperanza de esta semana');
      expect(saved?['version'], 2);
      expect((saved?['items'] as List).first['memberId'], 'member');
      expect(
        (saved?['items'] as List)
            .where((item) => item['enabled'] != false)
            .map((item) => item['title']),
        [
          'Bienvenida',
          'Rompehielo',
          'Palabra',
          'Oración',
          'Oración en parejas',
          'Lectura en equipo',
          'Despedida',
        ],
      );
      expect(
        (saved?['items'] as List).first['notes'],
        'Dar la bienvenida y presentar a los visitantes.',
      );
      expect(
        (saved?['items'] as List).firstWhere(
          (x) => x['title'] == 'Rompehielo',
        )['notes'],
        'Una pregunta para conocernos mejor.',
      );
      expect(
        (saved?['items'] as List).firstWhere(
          (x) => x['title'] == 'Alabanza',
        )['enabled'],
        false,
      );
      expect(
        (saved?['items'] as List).firstWhere(
          (x) => x['title'] == 'Rompehielo',
        )['enabled'],
        true,
      );
      expect(tester.takeException(), isNull);
      await capture(tester, key, 'qa-planner-fixed', pixelRatio: 1);
    },
  );

  testWidgets(
    'teacher sees course covers, shared attendance cards and profile last',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      Map<String, dynamic>? saved;
      Map<String, dynamic>? gradesSaved;
      final client = ApiClient();
      client.dio.interceptors.clear();
      client.dio.interceptors.add(
        InterceptorsWrapper(
          onRequest: (request, handler) {
            dynamic data = <String, dynamic>{};
            if (request.path == '/academy/courses') {
              data = [
                for (final name in ['Fundamentos', 'Vida cristiana'])
                  {
                    '_id': name,
                    'name': name,
                    'leaderId': 'teacher',
                    'status': 'ACTIVE',
                    'studentsCount': 1,
                  },
              ];
            }
            if (request.path.endsWith('/students')) {
              data = [
                {'memberId': 'ana', 'memberName': 'Ana'},
              ];
            }
            if (request.path.endsWith('/weekly')) {
              data = {
                'canReview': true,
                'items': [
                  {
                    'id': 'reflection',
                    'kind': 'activity',
                    'title': 'Reflexión semanal',
                  },
                ],
              };
            }
            if (request.path.endsWith('/submissions')) {
              data = [
                {
                  'gradable': true,
                  'attempts': [
                    {'id': 'pending'},
                  ],
                },
                {
                  'gradable': true,
                  'score': 17,
                  'attempts': [
                    {'id': 'reviewed'},
                  ],
                },
                {'gradable': true, 'attempts': []},
              ];
            }
            if (request.path.endsWith('/evaluations')) {
              data = [
                {'_id': 'exam', 'name': 'Evaluación demo', 'maxScore': 20},
              ];
            }
            if (request.path.endsWith('/grades')) {
              data = <dynamic>[];
              if (request.method == 'POST') {
                gradesSaved = Map<String, dynamic>.from(request.data);
              }
            }
            if (request.path.endsWith('/attendance')) {
              data = <dynamic>[];
              if (request.method == 'POST') {
                saved = Map<String, dynamic>.from(request.data);
              }
            }
            handler.resolve(Response(requestOptions: request, data: data));
          },
        ),
      );
      final repo = ApiCommunityRepository(client);
      final model = CommunityViewModel(repo)
        ..restoring = false
        ..personal = PersonalProfile.fromJson({
          'calendar': [
            {'kind': 'COURSE', 'courseId': 'studied', 'date': '2026-12-13'},
          ],
          'courses': [
            {
              '_id': 'studied',
              'name': 'Liderazgo y servicio',
              'leaderId': {'name': 'Ana'},
              'time': '19:00',
              'location': 'Aula de Vista Previa',
              'academicSummary': {'average': 17, 'attendancePercent': 80},
              'evaluations': [
                {'_id': 'assignment', 'name': 'Reflexión', 'maxScore': 20},
                {'_id': 'next', 'name': 'Proyecto final', 'maxScore': 20},
              ],
              'grades': [
                {
                  'evaluationId': 'assignment',
                  'score': 17,
                  'comment': 'Buena reflexión',
                },
              ],
              'attendanceHistory': [
                {'date': '2026-11-11', 'status': 'PRESENT'},
              ],
            },
            {'_id': 'empty', 'name': 'Primeros pasos'},
          ],
        })
        ..session = const Session(
          id: 'teacher',
          name: 'Maestro',
          email: 'teacher@example.test',
          churchName: 'Prueba',
          permissions: {'academy.teach'},
        );
      final notices = TestNotifications(repo);
      final courseCapture = GlobalKey();
      await tester.pumpWidget(
        RepaintBoundary(
          key: courseCapture,
          child: SheeplinkApp(model: model, notifications: notices),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        tester
            .widgetList<NavigationDestination>(
              find.byType(NavigationDestination),
            )
            .map((x) => x.label)
            .last,
        'Perfil',
      );
      await tester.tap(find.text('Cursos'));
      await tester.pumpAndSettle();
      expect(find.byType(CourseCover), findsNWidgets(2));
      await capture(tester, courseCapture, 'qa-course-tiles', pixelRatio: 1);
      await tester.tap(find.text('Fundamentos'));
      await tester.pumpAndSettle();
      expect(find.text('Resumen'), findsOneWidget);
      expect(find.text('Por hacer'), findsOneWidget);
      expect(find.text('Materiales y tareas'), findsOneWidget);
      expect(find.text('Revisar 1 entrega'), findsOneWidget);
      expect(find.text('Completar 1 nota'), findsOneWidget);
      await tester.tap(find.text('Notas').hitTestable());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Evaluación demo'));
      await tester.pumpAndSettle();
      await tester.enterText(find.widgetWithText(TextFormField, 'Nota'), '18');
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Comentario opcional'),
        'Buen trabajo',
      );
      await tester.ensureVisible(find.text('Guardar notas'));
      await tester.tap(find.text('Guardar notas'));
      await tester.pumpAndSettle();
      expect(gradesSaved?['records'], [
        {
          'evaluationId': 'exam',
          'memberId': 'ana',
          'score': 18,
          'comment': 'Buen trabajo',
        },
      ]);
      await tester.tap(find.text('Resumen'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Registrar asistencia'));
      await tester.pumpAndSettle();
      expect(find.byType(AttendancePersonCard), findsOneWidget);
      await tester.tap(find.text('Presente'));
      await tester.pumpAndSettle();
      await tester.fling(find.byType(TabBarView), const Offset(310, 0), 950);
      await tester.pumpAndSettle();
      expect(find.text('Registrar asistencia').hitTestable(), findsOneWidget);
      await tester.fling(find.byType(TabBarView), const Offset(-310, 0), 950);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Guardar asistencia'));
      await tester.pumpAndSettle();
      expect((saved?['records'] as List).first['present'], true);
      await capture(
        tester,
        courseCapture,
        'qa-course-attendance',
        pixelRatio: 1,
      );
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(find.byType(CourseCover), findsNWidgets(2));
      await tester.ensureVisible(find.text('Liderazgo y servicio'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Liderazgo y servicio'));
      await tester.pumpAndSettle();
      expect(find.text('Promedio actual').hitTestable(), findsOneWidget);
      expect(find.text('80%').hitTestable(), findsOneWidget);
      expect(find.textContaining('Aula de Vista Previa'), findsOneWidget);
      expect(find.text('Proyecto final').hitTestable(), findsOneWidget);
      await tester.tap(find.widgetWithText(Tab, 'Notas'));
      await tester.pumpAndSettle();
      expect(find.text('Pendiente de calificar').hitTestable(), findsOneWidget);
      expect(find.text('Buena reflexión'), findsOneWidget);
      await tester.fling(find.byType(TabBarView), const Offset(-310, 0), 950);
      await tester.pumpAndSettle();
      expect(find.text('Presente').hitTestable(), findsOneWidget);
      await tester.fling(find.byType(TabBarView), const Offset(310, 0), 950);
      await tester.pumpAndSettle();
      expect(find.text('Buena reflexión').hitTestable(), findsOneWidget);
      expect(find.text('Registrar asistencia'), findsNothing);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Primeros pasos'));
      await tester.tap(find.text('Primeros pasos'));
      await tester.pumpAndSettle();
      expect(find.text('Sin próxima clase programada'), findsOneWidget);
      expect(find.text('Aún no hay evaluaciones.'), findsOneWidget);
      expect(find.text('—').hitTestable(), findsNWidgets(2));
      await tester.tap(find.widgetWithText(Tab, 'Asistencia'));
      await tester.pumpAndSettle();
      expect(find.text('Aún no hay registros de asistencia.'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox());
      notices.dispose();
      model.dispose();
    },
  );

  testWidgets('journal edits one entry per day and shares the streak poster', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetViewInsets);
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    final shares = <Map<Object?, Object?>>[];
    messenger.setMockMethodCallHandler(shareChannel, (call) async {
      expect(call.method, 'share');
      shares.add(call.arguments as Map<Object?, Object?>);
      return 'test-target';
    });
    addTearDown(() => messenger.setMockMethodCallHandler(shareChannel, null));
    const reviewChannel = MethodChannel('dev.britannio.in_app_review');
    FlutterSecureStorage.setMockInitialValues({});
    addTearDown(() => FlutterSecureStorage.setMockInitialValues({}));
    var reviewRequests = 0;
    messenger.setMockMethodCallHandler(reviewChannel, (call) async {
      if (call.method == 'isAvailable') return true;
      expect(call.method, 'requestReview');
      reviewRequests++;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(reviewChannel, null));
    final client = ApiClient();
    client.dio.interceptors.clear();
    final entries = <String, Map<String, dynamic>>{};
    final writes = <String>[];
    var failEdit = false;
    var now = DateTime.utc(2026, 12, 10, 17);
    client.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (request, handler) {
          final Object? data;
          if (request.path == '/personal') {
            data = {
              'member': {'_id': 'member'},
            };
          } else if (request.method == 'PUT') {
            if (failEdit) {
              failEdit = false;
              handler.reject(
                DioException(
                  requestOptions: request,
                  type: DioExceptionType.badResponse,
                  response: Response(requestOptions: request, statusCode: 503),
                ),
              );
              return;
            }
            final entry = Map<String, dynamic>.from(request.data as Map);
            final day = entry['date'] as String;
            writes.add(day);
            data = entries[day] = {...entry, 'completed': true};
          } else {
            data = {
              'entry': entries[request.queryParameters['date']],
              'history': entries.values.toList(),
            };
          }
          handler.resolve(Response(requestOptions: request, data: data));
        },
      ),
    );
    final model = CommunityViewModel(ApiCommunityRepository(client));
    final key = GlobalKey();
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
                  padding: const EdgeInsets.all(20),
                  child: DailyJournal(model: model, now: () => now),
                ),
              ),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Lectura bíblica'), findsOneWidget);
    expect(find.text('0 días de racha'), findsOneWidget);
    expect(reviewRequests, 0);
    final save = find.widgetWithText(FilledButton, 'Guardar');
    final share = find.widgetWithText(TextButton, 'Compartir');
    final edit = find.text('Editar');
    final reflection = find.byType(TextField).last;
    void expectSameRow(Finder action) {
      expect(tester.getCenter(action).dx, lessThan(tester.getCenter(share).dx));
      expect(tester.getCenter(action).dy, tester.getCenter(share).dy);
    }

    expectSameRow(save);
    expect(tester.widget<TextButton>(share).onPressed, isNull);
    await tester.enterText(find.byType(TextField).first, 'Salmo 23');
    await tester.enterText(
      find.byType(TextField).last,
      'Una reflexión para hoy.',
    );
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    expect(tester.widget<TextButton>(share).onPressed, isNull);
    await tester.ensureVisible(save);
    await tester.tap(save);
    await tester.pumpAndSettle();
    expect(find.text('1 día de racha'), findsOneWidget);
    expect(reviewRequests, 1);

    expect(writes, ['2026-12-10']);
    expect(save, findsNothing);
    expect(find.byType(TextField), findsNothing);
    expect(find.text('Devocional registrado'), findsOneWidget);
    expect(find.text('Mañana podrás registrar otro.'), findsOneWidget);
    expectSameRow(edit);
    expect(tester.widget<TextButton>(share).onPressed, isNotNull);
    await tester.tap(share);
    await tester.pumpAndSettle();
    final shareStreak = find.text('Compartir racha');
    await tester.ensureVisible(shareStreak);
    await tester.tap(shareStreak);
    await tester.pumpAndSettle();
    final devotionalShare = shares.single;
    expect(devotionalShare['subject'], 'Mi devocional');
    expect(devotionalShare['text'], startsWith('Mi devocional'));
    expect(devotionalShare['text'], contains('Lectura bíblica\nSalmo 23'));
    expect(
      devotionalShare['text'],
      contains('Mi reflexión\nUna reflexión para hoy.'),
    );
    expect(devotionalShare['originWidth'], greaterThan(0));
    final preview = find.byType(BottomSheet);
    expect(
      find.descendant(of: preview, matching: find.text('Mi racha devocional')),
      findsOneWidget,
    );
    expect(
      find.descendant(of: preview, matching: find.text('1 día')),
      findsOneWidget,
    );
    expect(find.widgetWithText(FilledButton, 'Compartir'), findsOneWidget);
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();
    expect(preview, findsNothing);
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'qa-journal-fixed', pixelRatio: 1);

    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    final sheet = find.byType(BottomSheet);
    expect(sheet, findsOneWidget);
    expect(
      tester.getSize(sheet).height,
      inInclusiveRange(0.5 * 844, 0.6 * 844),
    );
    expect(
      tester.widget<TextField>(reflection).controller!.text,
      'Una reflexión para hoy.',
    );
    await capture(tester, key, 'qa-devotional-edit-sheet', pixelRatio: 1);
    final handle = find.byKey(const ValueKey('app-sheet-drag-handle'));
    await tester.drag(handle, const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(reflection, 'Cambio que se cancela.');
    tester.view.viewInsets = const FakeViewPadding(bottom: 300);
    await tester.pumpAndSettle();
    final update = find.widgetWithText(FilledButton, 'Guardar cambios');
    expect(tester.getBottomRight(update).dy, lessThanOrEqualTo(544));
    await tester.testTextInput.receiveAction(TextInputAction.done);
    tester.view.resetViewInsets();
    await tester.pumpAndSettle();
    expect(
      tester
          .widget<EditableText>(find.byType(EditableText).last)
          .focusNode
          .hasFocus,
      isFalse,
    );
    final cancel = find.text('Cancelar');
    await tester.drag(handle, const Offset(0, 160));
    await tester.pumpAndSettle();
    expect(find.text('Descartar cambios'), findsOneWidget);
    await tester.tap(find.text('Seguir editando'));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(reflection).controller!.text,
      'Cambio que se cancela.',
    );
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    final discard = find.text('Descartar cambios');
    await tester.tap(discard);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(writes, ['2026-12-10']);

    await tester.tap(edit);
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(reflection).controller!.text,
      'Una reflexión para hoy.',
    );
    await tester.enterText(reflection, 'Reflexión editada.');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();
    await tester.ensureVisible(update);
    failEdit = true;
    await tester.tap(update);
    await tester.pumpAndSettle();
    expect(sheet, findsOneWidget);
    expect(
      tester.widget<TextField>(reflection).controller!.text,
      'Reflexión editada.',
    );
    await tester.tap(update);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(tester.widget<TextButton>(share).onPressed, isNotNull);
    await tester.tap(share);
    await tester.pumpAndSettle();
    expect(shares.last['text'], contains('Reflexión editada.'));
    expect(reviewRequests, 1);
    expect(writes, ['2026-12-10', '2026-12-10']);
    expect(entries, hasLength(1));

    tester.view.physicalSize = const Size(320, 640);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    await tester.pumpAndSettle();
    expectSameRow(edit);
    expect(tester.takeException(), isNull);
    tester.view.physicalSize = const Size(1024, 768);
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'qa-journal-wide', pixelRatio: 1);

    await tester.ensureVisible(edit);
    await tester.tap(edit);
    await tester.pumpAndSettle();
    await tester.enterText(reflection, 'Borrador cerca de medianoche.');
    now = DateTime.utc(2026, 12, 11, 5);
    await tester.pump(const Duration(hours: 12));
    await tester.pumpAndSettle();
    expect(
      tester.widget<TextField>(reflection).controller!.text,
      'Borrador cerca de medianoche.',
    );
    await tester.ensureVisible(cancel);
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    await tester.tap(discard);
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
    expect(find.text('Mi devocional de hoy'), findsOneWidget);
    expect(tester.widget<TextField>(reflection).readOnly, isFalse);
    expect(tester.widget<TextField>(reflection).controller!.text, isEmpty);
    expect(save, findsOneWidget);
    expect(edit, findsNothing);
    expect(find.text('1 día de racha'), findsOneWidget);
    expect(writes, hasLength(2));
    await tester.pumpWidget(const SizedBox());
    model.dispose();
  });
}

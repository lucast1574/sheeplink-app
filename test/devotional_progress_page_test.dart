import 'dart:async';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:image/image.dart' as images;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:sheeplink/data/repositories/devotional_progress_api.dart';
import 'package:sheeplink/data/services/api_client.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/devotional_progress_page.dart';

class PreviewProgressApi extends DevotionalProgressApi {
  PreviewProgressApi({this.empty = false}) : super(ApiClient());

  final bool empty;

  @override
  Future<DevotionalRanking> ranking() async => DevotionalRanking({
    'own': {'position': null, 'daysToTop': empty ? 1 : 3},
    'top': [
      if (!empty)
        for (var i = 0; i < 10; i++)
          {
            'name': 'Participante ${i + 1}',
            'position': i + 1,
            'days': 20 - i,
            'isYou': false,
          },
    ],
  });

  @override
  Future<DevotionalProgress> progress() async => DevotionalProgress({
    'days': 4,
    'best': 14,
    'total': 27,
    'week': [
      for (var i = 0; i < 7; i++)
        {
          'day': DateTime(2026, 12, 7 + i).toIso8601String(),
          'done': i < 4,
          'today': i == 3,
        },
    ],
    'daily': {
      'devotional': true,
      'done': ['verse'],
    },
    'weekly': {'devotionals': 3, 'prayer': 1, 'attendance': false},
    'earned': ['first', 'streak'],
  });
}

void main() {
  setUpAll(() async {
    await initializeDateFormatting('es');
    final font = FontLoader('Figtree')
      ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
    await font.load();
  });

  Future<void> mount(WidgetTester tester, {bool empty = false}) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: DevotionalProgressPage(api: PreviewProgressApi(empty: empty)),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('Top 10 opens first with separate progress and missions tabs', (
    tester,
  ) async {
    await mount(tester);
    expect(find.text('Top 10 de mi iglesia'), findsOneWidget);
    expect(find.text('Para entrar al Top 10'), findsOneWidget);
    expect(find.text('Participante 1'), findsOneWidget);
    expect(find.text('4 días de racha'), findsNothing);

    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    expect(find.text('4 días de racha'), findsOneWidget);
    expect(find.text('Insignias'), findsOneWidget);
    expect(find.text('Misiones de hoy'), findsNothing);

    await tester.tap(find.text('Misiones'));
    await tester.pumpAndSettle();
    expect(find.text('Misiones de hoy'), findsOneWidget);
    expect(find.text('Esta semana'), findsOneWidget);
    expect(find.text('4 días de racha'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('progress shares a portrait PNG and localized caption', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync('streak-share-test');
    addTearDown(() => directory.deleteSync(recursive: true));
    const shareChannel = MethodChannel('dev.fluttercommunity.plus/share');
    const pathChannel = MethodChannel('plugins.flutter.io/path_provider');
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(
      pathChannel,
      (_) async => directory.path,
    );
    addTearDown(() => messenger.setMockMethodCallHandler(pathChannel, null));
    addTearDown(() => messenger.setMockMethodCallHandler(shareChannel, null));

    await mount(tester);
    await tester.tap(find.text('Progreso'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Compartir racha'));
    await tester.pumpAndSettle();

    expect(find.text('Mi racha devocional'), findsOneWidget);
    final shareButton = tester.widget<FilledButton>(
      find.ancestor(
        of: find.text('Compartir'),
        matching: find.byWidgetPredicate((widget) => widget is FilledButton),
      ),
    );
    final arguments = await tester.runAsync(() async {
      final share = Completer<Map<Object?, Object?>>();
      messenger.setMockMethodCallHandler(shareChannel, (call) async {
        share.complete(call.arguments as Map<Object?, Object?>);
        return 'test-target';
      });
      shareButton.onPressed!();
      return share.future.timeout(const Duration(seconds: 5));
    });
    expect(arguments!['text'], 'Mi racha devocional\n4 días · SheepLink');
    expect(arguments['mimeTypes'], ['image/png']);
    expect(arguments['originWidth'], greaterThan(0));
    final path = (arguments['paths'] as List<Object?>).single as String;
    final image = images.decodePng(File(path).readAsBytesSync())!;
    expect(image.width, 1080);
    expect(image.height, 1920);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  testWidgets('empty ranking tells members how to start a streak', (
    tester,
  ) async {
    await mount(tester, empty: true);
    expect(find.text('Sin rachas activas'), findsOneWidget);
    expect(
      find.text('Registra tu devocional para iniciar tu primera racha.'),
      findsOneWidget,
    );
    expect(find.text('Para entrar al Top 10'), findsNothing);
  });
}

import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/profile/views/profile_view.dart';
import 'package:sheeplink/domain/models/personal_profile.dart';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:image/image.dart' as raster;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:sheeplink/app/sheeplink_app.dart';
import 'package:sheeplink/data/services/notification_service.dart';
import 'package:sheeplink/domain/models/community.dart';
import 'package:sheeplink/ui/features/community/view_models/community_view_model.dart';
import 'fake_repository.dart';
import 'community_test.dart' show FakeGoogleIdentity;

class TestNotifications extends NotificationService {
  TestNotifications(super.repository);
  bool offer = false;
  bool systemPermission = false;
  int activationRequests = 0;
  bool failDisable = false;
  @override
  Future<void> disable() async {
    if (failDisable) throw StateError("offline");
  }

  @override
  Future<void> synchronize(
    List<Member> members,
    String timezone, {
    List<ServiceAssignment> assignments = const [],
  }) async {}
  @override
  bool get canActivate => offer;

  @override
  Future<bool> refreshPermission() async {
    if (enabled == systemPermission) return false;
    enabled = systemPermission;
    notifyListeners();
    return true;
  }

  @override
  Future<void> enable(
    List<Member> members,
    String timezone, {
    List<ServiceAssignment> assignments = const [],
  }) async {
    activationRequests++;
  }
}

Future<void> capture(
  WidgetTester tester,
  GlobalKey key,
  String name, {
  double pixelRatio = 2,
  bool jpeg = false,
}) async {
  await tester.runAsync(() async {
    final boundary =
        key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final image = await boundary.toImage(pixelRatio: pixelRatio);
    final png = await image.toByteData(format: ui.ImageByteFormat.png);
    final file = File('artifacts/$name.${jpeg ? 'jpg' : 'png'}');
    await file.parent.create(recursive: true);
    final bytes = png!.buffer.asUint8List();
    await file.writeAsBytes(
      jpeg ? raster.encodeJpg(raster.decodePng(bytes)!, quality: 95) : bytes,
    );
    image.dispose();
  });
}

void main() {
  setUpAll(() async {
    tz.initializeTimeZones();
    await initializeDateFormatting('es');
    final font = FontLoader('Figtree')
      ..addFont(rootBundle.load('assets/fonts/Figtree.ttf'));
    await font.load();
  });
  testWidgets('startup shows activation until the system grants permission', (
    tester,
  ) async {
    final repo = FakeRepository();
    final model = CommunityViewModel(repo);
    await model.restore();
    final notifications = TestNotifications(repo)..offer = true;
    await tester.pumpWidget(
      SheeplinkApp(model: model, notifications: notifications),
    );
    await tester.pumpAndSettle();
    final activate = find.text('Activar notificaciones');
    expect(activate, findsOneWidget);
    expect(notifications.activationRequests, 0);
    await tester.tap(activate);
    await tester.pumpAndSettle();
    expect(notifications.activationRequests, 1);
    expect(activate, findsOneWidget);

    notifications.systemPermission = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(activate, findsNothing);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    notifications.systemPermission = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
    expect(activate, findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    notifications.dispose();
    model.dispose();
  });
  testWidgets('logout succeeds when notification cleanup fails', (
    tester,
  ) async {
    final repo = FakeRepository();
    final model = CommunityViewModel(repo);
    await model.restore();
    final notifications = TestNotifications(repo)..failDisable = true;
    await tester.pumpWidget(
      SheeplinkApp(model: model, notifications: notifications),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cerrar sesión'));
    await tester.pumpAndSettle();
    expect(model.session, isNull);
    expect(find.text('Continuar con Google'), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    notifications.dispose();
    model.dispose();
  });
  testWidgets('Google login button opens community without email validation', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = FakeRepository();
    final model = CommunityViewModel(
      repository,
      googleIdentity: FakeGoogleIdentity('firebase-test-id'),
    )..restoring = false;
    final notifications = TestNotifications(repository);
    final key = GlobalKey();
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: SheeplinkApp(model: model, notifications: notifications),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Continuar con Google'), findsOneWidget);
    await capture(tester, key, 'login-google-mobile');
    await tester.tap(find.text('Continuar con Google'));
    await tester.pumpAndSettle();
    expect(repository.googleToken, 'firebase-test-id');
    expect(find.text('Mi célula'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    notifications.dispose();
    model.dispose();
  });
  testWidgets('simple navigation, attendance and profile-only logout', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeRepository(), key = GlobalKey();
    final model = CommunityViewModel(repo);
    await model.restore();
    final notifications = TestNotifications(repo);
    await tester.pumpWidget(
      RepaintBoundary(
        key: key,
        child: SheeplinkApp(model: model, notifications: notifications),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Cerrar sesión'), findsNothing);
    await capture(tester, key, 'today-mobile');
    await tester.tap(find.text('Mi célula'));
    await tester.pumpAndSettle();
    expect(find.text('Guardar reunión'), findsOneWidget);
    await tester.tap(find.byTooltip('Presente').first);
    await tester.pump();
    await tester.ensureVisible(find.text('Marcar pendientes como ausentes'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Marcar pendientes como ausentes'));
    await tester.pump();
    await tester.ensureVisible(find.text('Guardar reunión'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Guardar reunión'));
    await tester.pumpAndSettle();
    expect(repo.records.length, 3);
    expect(tester.takeException(), isNull);
    await capture(tester, key, 'attendance-mobile');
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.text('Cerrar sesión'), findsOneWidget);
    await capture(tester, key, 'profile-mobile');
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    notifications.dispose();
    model.dispose();
  });
  testWidgets('small phone and large text do not overflow', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 1.5;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    tester.view.physicalSize = const Size(320, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repo = FakeRepository();
    final model = CommunityViewModel(repo);
    await model.restore();
    final n = TestNotifications(repo);
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.5)),
        child: SheeplinkApp(model: model, notifications: n),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.tap(find.text('Mi célula'));
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    await tester.pumpWidget(const SizedBox());
    n.dispose();
    model.dispose();
  });
  testWidgets('profile opens the appropriate store for voluntary ratings', (
    tester,
  ) async {
    const channel = MethodChannel('plugins.flutter.io/url_launcher');
    final messenger = tester.binding.defaultBinaryMessenger;
    final urls = <String>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      expect(call.method, 'launch');
      urls.add((call.arguments as Map)['url'] as String);
      expect((call.arguments as Map)['useWebView'], isFalse);
      expect((call.arguments as Map)['useSafariVC'], isFalse);
      return true;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));

    final repository = FakeRepository();
    final model = CommunityViewModel(repository);
    await model.restore();
    final notifications = TestNotifications(repository);
    for (final (platform, label) in [
      (TargetPlatform.android, 'Valorar en Google Play'),
      (TargetPlatform.iOS, 'Valorar en App Store'),
    ]) {
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light.copyWith(platform: platform),
          home: Scaffold(
            body: SingleChildScrollView(
              child: ProfileView(model: model, notifications: notifications),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final rating = find.text(label);
      await tester.ensureVisible(rating);
      await tester.tap(rating);
      await tester.pumpAndSettle();
    }
    expect(urls, [
      'https://play.google.com/store/apps/details?id=app.sheeplink.sheeplink',
      'https://apps.apple.com/app/id6829374579?action=write-review',
    ]);
    await tester.pumpWidget(const SizedBox());
    notifications.dispose();
    model.dispose();
  });
}

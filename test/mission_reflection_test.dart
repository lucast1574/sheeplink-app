import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/l10n/locale.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/mission_reflection_sheet.dart';

void main() {
  testWidgets('requires a private reflection and preserves it on retry', (
    tester,
  ) async {
    var attempts = 0;
    String? saved;
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              child: Text(tr('Orar por una persona')),
              onPressed: () =>
                  askMissionReflection(context, 'prayer', (text) async {
                    if (attempts++ == 0) throw Exception('Sin conexión');
                    saved = text;
                  }),
            ),
          ),
        ),
      ),
    );
    final mission = find.text(tr('Orar por una persona'));
    final cancel = find.text(tr('Cancelar'));
    await tester.tap(mission);
    await tester.pumpAndSettle();
    expect(
      find.text(tr('¿Qué intención llevaste a la oración?')),
      findsOneWidget,
    );
    await tester.tap(cancel);
    await tester.pumpAndSettle();
    expect(attempts, 0);

    await tester.tap(mission);
    await tester.pumpAndSettle();
    final submit = find.widgetWithText(FilledButton, tr('Completar misión'));
    final field = find.byType(TextField);
    expect(tester.getTopRight(submit).dx, tester.getTopRight(field).dx);
    await tester.enterText(field, '  Paz  ');
    await tester.pump();
    expect(tester.widget<FilledButton>(submit).onPressed, isNull);

    const reflection = 'Pedí paz para mi familia.';
    await tester.enterText(field, '  $reflection  ');
    await tester.pump();
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(saved, isNull);
    expect(
      tester.widget<EditableText>(find.byType(EditableText)).controller.text,
      '  $reflection  ',
    );
    await tester.tap(submit);
    await tester.pumpAndSettle();
    expect(saved, reflection);
    expect(field, findsNothing);
  });

  testWidgets(
    'the reflection keyboard is easy to dismiss',
    variant: const TargetPlatformVariant({
      TargetPlatform.android,
      TargetPlatform.iOS,
    }),
    (tester) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = const Size(360, 640);
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetViewInsets);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () =>
                    askMissionReflection(context, 'prayer', (_) async {}),
                child: const Text('Abrir'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      final field = find.byType(TextField);
      final heading = find.text(tr('¿Qué intención llevaste a la oración?'));
      final saveButton = find.widgetWithText(
        FilledButton,
        tr('Completar misión'),
      );
      final cancelButton = find.widgetWithText(TextButton, tr('Cancelar'));
      expect(tester.getTopLeft(cancelButton).dx, tester.getTopLeft(field).dx);

      final editable = tester.widget<EditableText>(find.byType(EditableText));
      expect(editable.focusNode.hasFocus, isFalse);
      await tester.enterText(field, 'Pedí paz para mi familia.');
      tester.view.viewInsets = const FakeViewPadding(bottom: 300);
      await tester.pumpAndSettle();
      expect(tester.getBottomRight(saveButton).dy, lessThanOrEqualTo(340));

      await tester.tap(heading);
      await tester.pumpAndSettle();
      expect(editable.focusNode.hasFocus, isFalse);
      expect(field, findsOneWidget);

      await tester.tap(field);
      await tester.pumpAndSettle();
      expect(editable.focusNode.hasFocus, isTrue);
      await tester.testTextInput.receiveAction(TextInputAction.done);
      await tester.pumpAndSettle();
      expect(editable.focusNode.hasFocus, isFalse);
      expect(editable.controller.text, 'Pedí paz para mi familia.');

      await tester.tap(field);
      await tester.pumpAndSettle();
      await tester.dragFrom(
        Offset(tester.getTopLeft(field).dx - 8, tester.getCenter(field).dy),
        const Offset(0, -80),
      );
      await tester.pumpAndSettle();
      expect(editable.focusNode.hasFocus, isFalse);
      expect(field, findsOneWidget);

      tester.view.resetViewInsets();
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(field, findsOneWidget);
      await tester.tap(find.text(tr('Descartar cambios')));
      await tester.pumpAndSettle();
      expect(field, findsNothing);
    },
  );
}

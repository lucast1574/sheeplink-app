import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/l10n/locale.dart';
import 'package:sheeplink/ui/core/theme/app_theme.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/mission_reflection_dialog.dart';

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
}

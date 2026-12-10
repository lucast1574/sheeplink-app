import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sheeplink/data/repositories/devotional_progress_api.dart';
import 'package:sheeplink/ui/features/community/views/devotional_progress/streak_ranking_view.dart';

void main() {
  final ranking = DevotionalRanking({
    'own': {'position': null, 'daysToTop': 3},
    'top': [
      for (var i = 0; i < 10; i++)
        {
          'position': i + 1,
          'name': 'Persona ${i + 1}',
          'days': 20 - i,
          'isYou': false,
        },
    ],
  });

  Widget preview({bool reduceMotion = false}) => MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(disableAnimations: reduceMotion),
      child: Scaffold(
        body: SingleChildScrollView(child: StreakRankingView(ranking: ranking)),
      ),
    ),
  );
  Finder transitions() => find.descendant(
    of: find.byType(StreakRankingView),
    matching: find.byType(FadeTransition),
  );

  testWidgets('ranking reveals rows in order and settles fully', (
    tester,
  ) async {
    await tester.pumpWidget(preview());
    await tester.pump(const Duration(milliseconds: 115));
    final fades = tester.widgetList<FadeTransition>(transitions()).toList();
    expect(fades, hasLength(10));
    expect(fades.first.opacity.value, greaterThan(0.5));
    expect(fades.last.opacity.value, 0);
    await tester.pumpAndSettle();
    expect(fades.map((fade) => fade.opacity.value), everyElement(1));
  });

  testWidgets('reduced motion shows the ranking immediately', (tester) async {
    await tester.pumpWidget(preview(reduceMotion: true));
    expect(
      tester
          .widgetList<FadeTransition>(transitions())
          .map((fade) => fade.opacity.value),
      everyElement(1),
    );
  });
}

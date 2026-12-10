import 'package:flutter/material.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feedback_panel.dart';

String streakDaysLabel(int days) =>
    days == 1 ? tr('1 día') : tr('{{p0}} días', {'p0': days});

class StreakRankingView extends StatelessWidget {
  const StreakRankingView({super.key, required this.ranking});
  final DevotionalRanking ranking;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        tr('Top 10 de mi iglesia'),
        style: Theme.of(context).textTheme.titleLarge,
      ),
      const SizedBox(height: 12),
      FeedbackPanel(
        ranking.daysToTop > 0
            ? tr('Te faltan {{p0}} para entrar al Top 10.', {
                'p0': streakDaysLabel(ranking.daysToTop),
              })
            : tr('Tu puesto es el {{p0}}.', {'p0': ranking.position}),
      ),
      const SizedBox(height: 16),
      if (ranking.top.isEmpty)
        Text(tr('Todavía no hay rachas activas en tu iglesia.')),
      for (final row in ranking.top)
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12),
          tileColor: row.isYou ? AppTheme.leaf : null,
          leading: Text(
            '${row.position}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
          title: Text(row.isYou ? '${row.name} · ${tr('Tú')}' : row.name),
          trailing: Text(
            streakDaysLabel(row.days),
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
    ],
  );
}

import 'package:flutter/material.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/feedback_panel.dart';

String streakDaysLabel(int days) =>
    days == 1 ? tr('1 día') : tr('{{p0}} días', {'p0': days});

class StreakRankingView extends StatefulWidget {
  const StreakRankingView({super.key, required this.ranking});
  final DevotionalRanking ranking;

  @override
  State<StreakRankingView> createState() => _StreakRankingViewState();
}

class _StreakRankingViewState extends State<StreakRankingView>
    with SingleTickerProviderStateMixin {
  static const _duration = 420;
  late final _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: _duration),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (_entrance.isDismissed) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  Widget _reveal(int index, Widget child) {
    final delay = index * 22;
    final progress = _entrance.drive(
      CurveTween(
        curve: Interval(
          delay / _duration,
          (delay + 220) / _duration,
          curve: Curves.easeOutCubic,
        ),
      ),
    );
    return FadeTransition(
      opacity: progress,
      alwaysIncludeSemantics: true,
      child: SlideTransition(
        position: progress.drive(
          Tween(begin: const Offset(0, 0.15), end: Offset.zero),
        ),
        child: child,
      ),
    );
  }

  DevotionalRanking get ranking => widget.ranking;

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
      for (final (index, row) in ranking.top.indexed)
        _reveal(
          index,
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
        ),
    ],
  );
}

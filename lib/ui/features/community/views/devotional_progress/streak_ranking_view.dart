import 'package:flutter/material.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';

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

  @override
  Widget build(BuildContext context) {
    final ranking = widget.ranking;
    final titles = Theme.of(context).textTheme;
    final empty = ranking.top.isEmpty;
    final (String title, String detail) = switch (ranking) {
      _ when empty => (
        tr('Sin rachas activas'),
        tr('Registra tu devocional para iniciar tu primera racha.'),
      ),
      DevotionalRanking(daysToTop: 0, position: final int position) => (
        '#$position',
        tr('Tu puesto en la iglesia'),
      ),
      _ => (streakDaysLabel(ranking.daysToTop), tr('Para entrar al Top 10')),
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(tr('Top 10 de mi iglesia'), style: titles.titleLarge),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.leaf,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const DecoratedBox(
                decoration: BoxDecoration(
                  color: AppTheme.paper,
                  borderRadius: BorderRadius.all(Radius.circular(12)),
                ),
                child: SizedBox.square(
                  dimension: 48,
                  child: Center(
                    child: AppIcon(Symbol.award, color: AppTheme.forest),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: (empty ? titles.titleLarge : titles.headlineMedium)
                          ?.copyWith(color: AppTheme.forest),
                    ),
                    const SizedBox(height: 4),
                    Text(detail, style: titles.bodyMedium),
                  ],
                ),
              ),
            ],
          ),
        ),
        if (!empty) const SizedBox(height: 20),
        for (final (index, row) in ranking.top.indexed)
          _reveal(
            index,
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Material(
                color: row.isYou ? AppTheme.leaf : AppTheme.surface,
                borderRadius: BorderRadius.circular(12),
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 12),
                  leading: Container(
                    constraints: const BoxConstraints(
                      minWidth: 32,
                      minHeight: 32,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: row.position <= 3 ? AppTheme.leaf : AppTheme.paper,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Align(
                      widthFactor: 1,
                      heightFactor: 1,
                      child: Text(
                        '${row.position}',
                        style: titles.titleSmall?.copyWith(
                          color: AppTheme.forest,
                        ),
                      ),
                    ),
                  ),
                  title: Text(row.name),
                  subtitle: row.isYou ? Text(tr('Tú')) : null,
                  trailing: Text(
                    streakDaysLabel(row.days),
                    style: titles.titleMedium,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}

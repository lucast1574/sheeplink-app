import 'package:flutter/material.dart';
import '../devotional_streak_card.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';
import 'streak_labels.dart';
import 'streak_share_sheet.dart';

class StreakStatsView extends StatelessWidget {
  const StreakStatsView({super.key, required this.progress});
  final DevotionalProgress progress;

  static const _badges = {
    'first': (Symbol.plus, 'Primer paso', 'Primer devocional'),
    'streak': (Symbol.flame, 'Constancia', '7 días seguidos'),
    'word': (Symbol.book, 'En la Palabra', '30 devocionales'),
    'prayer': (Symbol.heart, 'Vida de oración', '7 días de oración'),
    'community': (Symbol.people, 'Comunidad', 'Participar en una célula'),
    'perseverance': (Symbol.award, 'Perseverancia', '100 devocionales'),
  };

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DevotionalStreakCard(days: progress.days, week: progress.week),
        const SizedBox(height: 20),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _stat(
                context,
                tr('Récord personal'),
                streakDaysLabel(progress.best),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _stat(
                context,
                tr('Devocionales realizados'),
                '${progress.total}',
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        FilledButton.icon(
          onPressed: progress.days > 0
              ? () => showStreakShareSheet(context, progress.days)
              : null,
          icon: const AppIcon(Symbol.share, size: 18),
          label: Text(tr('Compartir racha')),
        ),
        const SizedBox(height: 24),
        Text(tr('Insignias'), style: titles.titleLarge),
        const SizedBox(height: 8),
        for (final badge in _badges.entries)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: AppIcon(
              badge.value.$1,
              color: progress.earned.contains(badge.key)
                  ? AppTheme.forest
                  : AppTheme.muted,
            ),
            title: Text(tr(badge.value.$2)),
            subtitle: Text(tr(badge.value.$3)),
            trailing: progress.earned.contains(badge.key)
                ? Tooltip(
                    message: tr('Conseguida'),
                    child: const AppIcon(Symbol.check, color: AppTheme.forest),
                  )
                : Text(tr('Pendiente'), style: titles.bodySmall),
          ),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, String value) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(value, style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 4),
      Text(label),
    ],
  );
}

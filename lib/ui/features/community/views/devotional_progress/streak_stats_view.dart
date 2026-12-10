import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';
import 'streak_labels.dart';
import 'streak_share_sheet.dart';

class StreakStatsView extends StatelessWidget {
  const StreakStatsView({super.key, required this.progress, this.recovery});
  final DevotionalProgress progress;
  final Widget? recovery;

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
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Racha actual'), style: titles.bodyMedium),
              const SizedBox(height: 4),
              Row(
                children: [
                  const AppIcon(Symbol.flame, color: AppTheme.forest, size: 28),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      streakDaysLabel(progress.days),
                      style: titles.headlineMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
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
              const SizedBox(height: 16),
              Row(
                children: [
                  for (final entry in progress.week)
                    Expanded(
                      child: Semantics(
                        label:
                            '${displayDate(entry.day, weekday: true)} · ${tr(entry.done ? 'Completado' : 'Pendiente')}',
                        excludeSemantics: true,
                        child: Column(
                          children: [
                            Text(
                              DateFormat.E(appLocale)
                                  .format(entry.day)
                                  .characters
                                  .first
                                  .toUpperCase(),
                              style: TextStyle(
                                color: entry.today
                                    ? AppTheme.forest
                                    : AppTheme.muted,
                                fontWeight: entry.today
                                    ? FontWeight.w700
                                    : FontWeight.w400,
                              ),
                            ),
                            const SizedBox(height: 6),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: entry.done
                                    ? AppTheme.forest
                                    : AppTheme.control,
                              ),
                              child: const SizedBox.square(dimension: 10),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: TextButton.icon(
                  onPressed: progress.days > 0
                      ? () => showStreakShareSheet(context, progress.days)
                      : null,
                  icon: const AppIcon(Symbol.share, size: 18),
                  label: Text(tr('Compartir racha')),
                ),
              ),
            ],
          ),
        ),
        ?recovery,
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

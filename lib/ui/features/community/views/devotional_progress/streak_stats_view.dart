import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';
import 'streak_ranking_view.dart';

class StreakStatsView extends StatelessWidget {
  const StreakStatsView({
    super.key,
    required this.progress,
    required this.onMission,
    this.recovery,
  });
  final DevotionalProgress progress;
  final Widget? recovery;
  final void Function(String key, bool done)? onMission;

  static const _missions = {
    'devotional': 'Realizar mi devocional',
    'verse': 'Leer el versículo del día',
    'prayer': 'Orar por una persona',
    'gratitude': 'Escribir un motivo de gratitud',
    'chapter': 'Leer un capítulo de la Biblia',
  };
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
    final completed = progress.done.length + (progress.completedToday ? 1 : 0);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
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
                        DateFormat.E(
                          appLocale,
                        ).format(entry.day).characters.first.toUpperCase(),
                        style: TextStyle(
                          color: entry.today ? AppTheme.forest : AppTheme.muted,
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
        ?recovery,
        const SizedBox(height: 28),
        Row(
          children: [
            Expanded(
              child: Text(tr('Misiones de hoy'), style: titles.titleLarge),
            ),
            Text('$completed / 5'),
          ],
        ),
        const SizedBox(height: 12),
        LinearProgressIndicator(
          value: completed / 5,
          borderRadius: BorderRadius.circular(6),
        ),
        const SizedBox(height: 8),
        for (final entry in _missions.entries)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(tr(entry.value)),
            value: entry.key == 'devotional'
                ? progress.completedToday
                : progress.done.contains(entry.key),
            onChanged: entry.key == 'devotional' || onMission == null
                ? null
                : (value) => onMission!(entry.key, value == true),
          ),
        const SizedBox(height: 24),
        Text(tr('Esta semana'), style: titles.titleLarge),
        const SizedBox(height: 8),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Registrar 3 devocionales')),
          trailing: Text('${progress.weekDevotionals.clamp(0, 3)} / 3'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Orar en 3 días')),
          trailing: Text('${progress.weekPrayer.clamp(0, 3)} / 3'),
        ),
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(tr('Participar en tu célula')),
          trailing: Text(progress.weekAttendance ? '1 / 1' : '0 / 1'),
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
      Text(label),
      const SizedBox(height: 4),
      Text(value, style: Theme.of(context).textTheme.titleLarge),
    ],
  );
}

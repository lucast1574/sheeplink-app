import 'package:flutter/material.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../l10n/locale.dart';

class StreakMissionsView extends StatelessWidget {
  const StreakMissionsView({
    super.key,
    required this.progress,
    required this.onMission,
  });

  final DevotionalProgress progress;
  final void Function(String key, bool done)? onMission;

  static const _missions = {
    'devotional': 'Realizar mi devocional',
    'verse': 'Leer el versículo del día',
    'prayer': 'Orar por una persona',
    'gratitude': 'Escribir un motivo de gratitud',
    'chapter': 'Leer un capítulo de la Biblia',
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
      ],
    );
  }
}

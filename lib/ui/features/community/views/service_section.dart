import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../l10n/locale.dart';
import '../../../../domain/models/personal_profile.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';

class ServiceSection extends StatelessWidget {
  const ServiceSection({super.key, required this.assignments});
  final List<ServiceAssignment> assignments;
  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming =
        assignments
            .where(
              (shift) =>
                  shift.confirmed &&
                  shift.startsAt.add(const Duration(hours: 3)).isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            const AppIcon(Symbol.calendar, size: 22),
            const SizedBox(width: 10),
            Expanded(child: Text(tr('Tu servicio'), style: text.titleLarge)),
          ],
        ),
        if (upcoming.isEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 16),
            child: Text(
              tr(
                'No tienes turnos próximos asignados. Cuando tu líder programe uno, aparecerá aquí.',
              ),
            ),
          ),
        for (final shift in upcoming.take(3))
          Container(
            margin: const EdgeInsets.only(top: 16),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  toBeginningOfSentenceCase(
                    displayDate(shift.startsAt, weekday: true),
                  ),
                  style: text.bodySmall,
                ),
                const SizedBox(height: 8),
                Text(shift.ministry, style: text.titleLarge),
                const SizedBox(height: 4),
                Text(
                  [
                    if (shift.role.isNotEmpty) shift.role,
                    DateFormat.jm(appLocale).format(shift.startsAt),
                  ].join(' · '),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

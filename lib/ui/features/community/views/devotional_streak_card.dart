import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../domain/models/devotional_journal.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';

class DevotionalStreakCard extends StatelessWidget {
  const DevotionalStreakCard({
    super.key,
    required this.days,
    required this.week,
    this.onOpen,
  });
  factory DevotionalStreakCard.fromJournal(
    DevotionalJournal journal, {
    VoidCallback? onOpen,
  }) {
    final monday = journal.day.subtract(
      Duration(days: journal.day.weekday - 1),
    );
    return DevotionalStreakCard(
      days: journal.streak,
      onOpen: onOpen,
      week: List.generate(7, (index) {
        final day = monday.add(Duration(days: index));
        return (
          day: day,
          done: journal.completedDays.contains(devotionalDateKey(day)),
          today: day == journal.day,
        );
      }),
    );
  }
  final int days;
  final List<({DateTime day, bool done, bool today})> week;
  final VoidCallback? onOpen;
  @override
  Widget build(BuildContext context) {
    final label = days == 0
        ? tr('Inicia tu racha')
        : days == 1
        ? tr('1 día de racha')
        : tr('{{p0}} días de racha', {'p0': days});
    return Material(
      color: AppTheme.leaf,
      borderRadius: BorderRadius.circular(22),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onOpen,
        child: CustomPaint(
          painter: const _Waves(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 20, 12, 18),
            child: Column(
              children: [
                Row(
                  children: [
                    const AppIcon(
                      Symbol.flame,
                      color: AppTheme.forest,
                      size: 26,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Semantics(
                        liveRegion: true,
                        child: Text(
                          label,
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(
                                color: AppTheme.forest,
                                fontWeight: FontWeight.w700,
                              ),
                        ),
                      ),
                    ),
                    if (onOpen != null)
                      const AppIcon(
                        Symbol.chevron,
                        color: AppTheme.forest,
                        size: 20,
                      ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    for (final item in week)
                      Expanded(
                        child: _day(context, item.day, item.done, item.today),
                      ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _day(BuildContext context, DateTime date, bool done, bool today) {
    final day = DateFormat.E(appLocale).format(date).replaceAll('.', '');
    return Semantics(
      label: displayDate(date, weekday: true),
      checked: done,
      selected: today,
      excludeSemantics: true,
      child: Column(
        children: [
          FittedBox(
            child: Text(
              toBeginningOfSentenceCase(day),
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ),
          const SizedBox(height: 8),
          FittedBox(
            child: AnimatedContainer(
              duration: MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 220),
              width: 31,
              height: 31,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: done ? AppTheme.forest : Colors.white70,
                border: today
                    ? Border.all(color: AppTheme.forest, width: 2)
                    : null,
              ),
              child: done
                  ? const AppIcon(Symbol.check, size: 18, color: Colors.white)
                  : Text(
                      '${date.day}',
                      style: const TextStyle(
                        color: AppTheme.forest,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Waves extends CustomPainter {
  const _Waves();
  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..color = AppTheme.forest.withValues(alpha: .15);
    for (var i = 0; i < 5; i++) {
      final y = i * 5.0 - 20;
      canvas.drawPath(
        Path()
          ..moveTo(w * .47, y - 3)
          ..cubicTo(w * .65, y - 3, w * .7, y + 42, w * .84, y + 21)
          ..quadraticBezierTo(w * .96, y + 2, w + 5, y + 11),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_Waves oldDelegate) => false;
}

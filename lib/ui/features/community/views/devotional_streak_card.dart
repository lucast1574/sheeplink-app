import 'package:flutter/material.dart';

import '../../../../domain/models/devotional_journal.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import 'devotional_progress/streak_share_sheet.dart';

class DevotionalStreakCard extends StatelessWidget {
  const DevotionalStreakCard({super.key, required this.journal});

  final DevotionalJournal journal;

  @override
  Widget build(BuildContext context) {
    final days = journal.streak;
    final count = days == 1
        ? tr('1 día de racha')
        : tr('{{p0}} días de racha', {'p0': days});
    final accent = days > 0 ? AppTheme.forest : AppTheme.muted;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  AnimatedSwitcher(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 300),
                    reverseDuration: Duration.zero,
                    switchInCurve: Curves.easeOutCubic,
                    transitionBuilder: (child, animation) => ScaleTransition(
                      scale: animation.drive(Tween(begin: 0.78, end: 1.0)),
                      child: child,
                    ),
                    child: AppIcon(
                      Symbol.flame,
                      key: ValueKey(days),
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Semantics(
                      liveRegion: true,
                      child: Text(
                        count,
                        style: Theme.of(
                          context,
                        ).textTheme.titleMedium?.copyWith(color: accent),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (days > 0)
              TextButton.icon(
                onPressed: () => showStreakShareSheet(context, days),
                icon: const AppIcon(Symbol.share, size: 18),
                label: Text(tr('Compartir racha')),
              ),
          ],
        ),
      ),
    );
  }
}

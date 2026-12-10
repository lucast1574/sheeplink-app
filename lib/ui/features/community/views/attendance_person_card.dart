import '../../../../l10n/locale.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';

class AttendancePersonCard extends StatelessWidget {
  const AttendancePersonCard({
    super.key,
    required this.name,
    required this.present,
    required this.onChanged,
    this.onClear,
    this.compact = false,
  });
  final bool compact;
  final String name;
  final bool? present;
  final ValueChanged<bool>? onChanged;
  final VoidCallback? onClear;
  @override
  Widget build(BuildContext context) {
    if (compact && MediaQuery.textScalerOf(context).scale(14) <= 20) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Expanded(
              child: Text(name, style: Theme.of(context).textTheme.bodyLarge),
            ),
            const SizedBox(width: 12),
            for (final mark in [true, false]) ...[
              _AttendanceMark(
                compact: true,
                present: mark,
                selected: present == mark,
                onTap: onChanged == null
                    ? null
                    : () {
                        if (present == mark && onClear != null) {
                          onClear!();
                        } else {
                          onChanged!(mark);
                        }
                      },
              ),
              if (mark) const SizedBox(width: 8),
            ],
          ],
        ),
      );
    }
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  name,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (present != null && onClear != null)
                IconButton(
                  tooltip: tr('Quitar marca'),
                  onPressed: onClear,
                  icon: const AppIcon(Symbol.close, size: 18),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _AttendanceMark(
                  present: true,
                  selected: present == true,
                  onTap: onChanged == null ? null : () => onChanged!(true),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _AttendanceMark(
                  present: false,
                  selected: present == false,
                  onTap: onChanged == null ? null : () => onChanged!(false),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _AttendanceMark extends StatelessWidget {
  const _AttendanceMark({
    required this.present,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  final bool present;
  final bool selected;
  final VoidCallback? onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final (markColor, onMarkColor) = present
        ? (colors.primary, colors.onPrimary)
        : (colors.error, colors.onError);
    final label = tr(present ? 'Presente' : 'Ausente');
    final icon = AppIcon(
      present ? Symbol.check : Symbol.close,
      size: compact ? 20 : 18,
    );
    final style = TextButton.styleFrom(
      backgroundColor: selected ? markColor : colors.surfaceContainerHighest,
      foregroundColor: selected ? onMarkColor : colors.onSurfaceVariant,
      disabledBackgroundColor: selected ? markColor : null,
      disabledForegroundColor: selected ? onMarkColor : null,
      minimumSize: const Size(48, 48),
      padding: compact ? EdgeInsets.zero : const EdgeInsets.all(12),
      shape: selected
          ? RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))
          : null,
      animationDuration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : null,
    );
    return Semantics(
      selected: selected,
      child: compact
          ? IconButton(
              tooltip: label,
              onPressed: onTap,
              style: style,
              icon: icon,
            )
          : TextButton.icon(
              onPressed: onTap,
              style: style,
              icon: selected ? icon : null,
              label: Text(
                label,
                style: TextStyle(
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
    );
  }
}

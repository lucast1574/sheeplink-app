import 'package:flutter/material.dart';

import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';

class PlannerActivityTile extends StatelessWidget {
  const PlannerActivityTile({
    super.key,
    required this.title,
    required this.minutes,
    required this.subtitle,
    required this.onTap,
  });

  final String title, subtitle;
  final int minutes;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Divider(height: 1, color: AppTheme.control),
      ListTile(
        contentPadding: EdgeInsets.zero,
        minTileHeight: 48,
        minVerticalPadding: 4,
        title: Text(title, style: Theme.of(context).textTheme.titleMedium),
        subtitle: Text(subtitle),
        trailing: Text(
          tr('{{p0}} min', {'p0': minutes}),
          style: const TextStyle(color: AppTheme.muted),
        ),
        onTap: onTap,
      ),
    ],
  );
}

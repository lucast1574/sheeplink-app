import 'package:flutter/material.dart';

import '../../../../data/repositories/devotional_progress_api.dart';
import '../../../../data/services/api_client.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';

class DevotionalChallengesPanel extends StatefulWidget {
  const DevotionalChallengesPanel({super.key, required this.api});
  final DevotionalProgressApi api;
  @override
  State<DevotionalChallengesPanel> createState() =>
      _DevotionalChallengesPanelState();
}

class _DevotionalChallengesPanelState extends State<DevotionalChallengesPanel> {
  late Future<List<DevotionalChallenge>> entries = widget.api.challenges();
  bool busy = false;
  String? error;

  Future<void> join(String id) async {
    setState(() {
      busy = true;
      error = null;
    });
    try {
      final updated = await widget.api.join(id);
      if (mounted) setState(() => entries = Future.value(updated));
    } catch (cause) {
      if (mounted) setState(() => error = friendlyError(cause));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: AppTheme.surface,
      borderRadius: BorderRadius.circular(18),
    ),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr('Retos activos'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          if (error case final message?) FeedbackPanel(message, error: true),
          FutureBuilder(
            future: entries,
            builder: (context, snapshot) {
              if (snapshot.hasError) {
                return TextButton(
                  onPressed: () =>
                      setState(() => entries = widget.api.challenges()),
                  child: Text(tr('Reintentar')),
                );
              }
              if (!snapshot.hasData) return const LinearProgressIndicator();
              return Column(
                children: [
                  for (final entry in snapshot.data!)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: _ChallengeRow(
                        entry: entry,
                        onJoin: busy ? null : () => join(entry.id),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    ),
  );
}

class _ChallengeRow extends StatelessWidget {
  const _ChallengeRow({required this.entry, required this.onJoin});
  final DevotionalChallenge entry;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final (icon, label) = switch (entry.id) {
      'prayer' => (Symbol.heart, '7 días de oración'),
      'gratitude' => (Symbol.award, '30 días de gratitud'),
      _ => (Symbol.book, '21 días con Dios'),
    };
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: AppIcon(icon, size: 20, color: AppTheme.forest),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr(label), style: Theme.of(context).textTheme.titleMedium),
              const SizedBox(height: 4),
              Text(tr('{{p0}} participantes', {'p0': entry.participants})),
              if (entry.joined) ...[
                const SizedBox(height: 6),
                Text(
                  entry.days == entry.target
                      ? tr('Completado')
                      : '${entry.days} / ${entry.target}',
                ),
                const SizedBox(height: 6),
                LinearProgressIndicator(
                  value: entry.days / entry.target,
                  borderRadius: BorderRadius.circular(6),
                ),
              ],
            ],
          ),
        ),
        if (!entry.joined)
          TextButton(onPressed: onJoin, child: Text(tr('Unirme'))),
      ],
    );
  }
}

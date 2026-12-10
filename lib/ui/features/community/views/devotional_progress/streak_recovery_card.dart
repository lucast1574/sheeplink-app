import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../data/services/api_client.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/app_icon.dart';
import '../../../../core/widgets/feedback_panel.dart';

// Enable only in distributions that permit external digital purchases.
const streakWebCheckout = bool.fromEnvironment('STREAK_WEB_CHECKOUT');

class StreakRecoveryCard extends StatefulWidget {
  const StreakRecoveryCard({
    super.key,
    required this.api,
    required this.onReturn,
  });

  final DevotionalProgressApi api;
  final VoidCallback onReturn;

  @override
  State<StreakRecoveryCard> createState() => _StreakRecoveryCardState();
}

class _StreakRecoveryCardState extends State<StreakRecoveryCard> {
  late Future<DevotionalRecoveryOffer?> offer = widget.api.recoveryOffer();
  late final AppLifecycleListener lifecycle;
  bool opening = false;
  bool checkoutOpened = false;
  String? error;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refreshAfterCheckout);
  }

  void refreshAfterCheckout() {
    if (!checkoutOpened) return;
    checkoutOpened = false;
    setState(() {
      offer = widget.api.recoveryOffer();
    });
    widget.onReturn();
  }

  Future<void> checkout(String day) async {
    if (opening) return;
    setState(() {
      opening = true;
      error = null;
    });
    try {
      final url = await widget.api.openRecoveryCheckout(day);
      if (!mounted) return;
      checkoutOpened = true;
      if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
        throw StateError('No browser');
      }
    } catch (cause) {
      checkoutOpened = false;
      if (mounted) setState(() => error = friendlyError(cause));
    } finally {
      if (mounted) setState(() => opening = false);
    }
  }

  @override
  void dispose() {
    lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: offer,
    builder: (context, snapshot) {
      final recovery = snapshot.data;
      if (recovery == null) return const SizedBox.shrink();
      final date = DateFormat.MMMMd(
        appLocale,
      ).format(DateTime.parse(recovery.day));
      final price = NumberFormat.currency(
        locale: appLocale,
        name: recovery.currency.toUpperCase(),
      ).format(recovery.amount / 100);
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const AppIcon(Symbol.calendar, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tr('Recuperar mi racha'),
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Completa el devocional del {{p0}} para volver a sumar ese día a tu racha.',
                    {'p0': date},
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  tr('Pago único opcional en la web.'),
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: opening ? null : () => checkout(recovery.day),
                  child: Text(
                    opening
                        ? tr('Un momento…')
                        : tr('Recuperar por {{p0}}', {'p0': price}),
                  ),
                ),
                if (error case final message?) ...[
                  const SizedBox(height: 12),
                  FeedbackPanel(message, error: true),
                ],
              ],
            ),
          ),
        ),
      );
    },
  );
}

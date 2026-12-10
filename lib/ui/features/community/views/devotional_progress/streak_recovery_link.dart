import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../data/services/api_client.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/widgets/feedback_panel.dart';

// Enable only in distributions that permit external digital purchases.
const streakWebCheckout = bool.fromEnvironment('STREAK_WEB_CHECKOUT');

class StreakRecoveryLink extends StatefulWidget {
  const StreakRecoveryLink({
    super.key,
    required this.api,
    required this.onReturn,
  });

  final DevotionalProgressApi api;
  final VoidCallback onReturn;

  @override
  State<StreakRecoveryLink> createState() => _StreakRecoveryLinkState();
}

class _StreakRecoveryLinkState extends State<StreakRecoveryLink> {
  late Future<bool> canRecover = widget.api.canRecoverStreak();
  late final AppLifecycleListener lifecycle;
  bool opening = false;
  bool browserOpened = false;
  String? error;

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(onResume: refreshAfterBrowser);
  }

  void refreshAfterBrowser() {
    if (!browserOpened) return;
    browserOpened = false;
    setState(() {
      canRecover = widget.api.canRecoverStreak();
    });
    widget.onReturn();
  }

  Future<void> openRecoveryPage() async {
    if (opening) return;
    setState(() {
      opening = true;
      error = null;
    });
    try {
      browserOpened = true;
      if (!await launchUrl(
        widget.api.recoveryPage,
        mode: LaunchMode.externalApplication,
      )) {
        throw StateError('No browser');
      }
    } catch (cause) {
      browserOpened = false;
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
  Widget build(BuildContext context) => FutureBuilder<bool>(
    future: canRecover,
    builder: (context, snapshot) {
      if (snapshot.data != true) return const SizedBox.shrink();
      return Padding(
        padding: const EdgeInsets.only(top: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            OutlinedButton(
              style: OutlinedButton.styleFrom(minimumSize: const Size(48, 48)),
              onPressed: opening ? null : openRecoveryPage,
              child: Text(tr(opening ? 'Un momento…' : 'Recuperar mi racha')),
            ),
            if (error case final message?) ...[
              const SizedBox(height: 12),
              FeedbackPanel(message, error: true),
            ],
          ],
        ),
      );
    },
  );
}

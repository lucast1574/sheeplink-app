import 'package:flutter/material.dart';

import '../../../l10n/locale.dart';
import 'feedback_panel.dart';

class ModalDraftGuard extends StatelessWidget {
  const ModalDraftGuard({
    super.key,
    required this.dirty,
    required this.saving,
    required this.builder,
    this.discardMessage,
  });

  final bool dirty;
  final bool saving;
  final Widget Function(VoidCallback? cancel) builder;
  final String? discardMessage;

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;

    Future<void> cancel() async {
      FocusScope.of(context).unfocus();
      if (dirty &&
          !await confirmDiscard(
            context,
            message: discardMessage ?? tr('Perderás los cambios sin guardar.'),
          )) {
        return;
      }
      if (context.mounted && ModalRoute.isCurrentOf(context) == true) {
        Navigator.of(context).pop();
      }
    }

    return PopScope(
      canPop: !saving && !dirty && !keyboardOpen,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop || saving) return;
        if (keyboardOpen) {
          FocusScope.of(context).unfocus();
        } else {
          cancel();
        }
      },
      child: builder(saving ? null : cancel),
    );
  }
}

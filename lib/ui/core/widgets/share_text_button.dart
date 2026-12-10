import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/locale.dart';
import 'app_icon.dart';

class ShareTextButton extends StatelessWidget {
  const ShareTextButton({
    super.key,
    required this.label,
    required this.title,
    required this.text,
  });

  final String label;
  final String title;
  final String? text;

  Future<void> _share(BuildContext buttonContext, String message) async {
    final box = buttonContext.findRenderObject() as RenderBox;
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          title: title,
          subject: title,
          text: message,
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (result.status != ShareResultStatus.unavailable) return;
    } catch (_) {
      // Keep the button available if the system cannot open its share sheet.
    }
    if (buttonContext.mounted) {
      ScaffoldMessenger.of(buttonContext).showSnackBar(
        SnackBar(
          content: Text(tr('No se pudo compartir. Inténtalo de nuevo.')),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final message = text;
    return TextButton.icon(
      onPressed: message == null ? null : () => _share(context, message),
      icon: const AppIcon(Symbol.share, size: 18),
      label: Text(label),
    );
  }
}

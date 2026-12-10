import 'package:flutter/material.dart';

import '../../../../../data/services/api_client.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/widgets/feedback_panel.dart';

const _prompts = {
  'verse': '¿Qué te dejó el versículo de hoy?',
  'prayer': '¿Qué intención llevaste a la oración?',
  'gratitude': '¿Por qué das gracias hoy?',
  'chapter': '¿Qué idea te quedó del capítulo?',
};

Future<void> askMissionReflection(
  BuildContext context,
  String key,
  Future<void> Function(String) onSave,
) => showDialog<void>(
  context: context,
  barrierDismissible: false,
  builder: (_) =>
      _MissionReflectionDialog(prompt: _prompts[key]!, onSave: onSave),
);

class _MissionReflectionDialog extends StatefulWidget {
  const _MissionReflectionDialog({required this.prompt, required this.onSave});

  final String prompt;
  final Future<void> Function(String) onSave;

  @override
  State<_MissionReflectionDialog> createState() =>
      _MissionReflectionDialogState();
}

class _MissionReflectionDialogState extends State<_MissionReflectionDialog> {
  String reflection = '';
  String? error;
  bool sending = false;

  Future<void> save() async {
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await widget.onSave(reflection);
      if (mounted) Navigator.pop(context);
    } catch (cause) {
      if (mounted) {
        setState(() {
          sending = false;
          error = friendlyError(cause);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !sending,
    child: AlertDialog(
      title: Text(tr(widget.prompt)),
      scrollable: true,
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            minLines: 3,
            maxLines: 5,
            maxLength: 300,
            readOnly: sending,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (value) => setState(() => reflection = value.trim()),
            decoration: InputDecoration(
              labelText: tr('Reflexión personal'),
              helperText: tr('Privada · Mínimo 12 caracteres'),
              helperMaxLines: 2,
            ),
          ),
          if (error case final message?) ...[
            const SizedBox(height: 12),
            FeedbackPanel(message, error: true),
          ],
        ],
      ),
      actions: [
        TextButton(
          onPressed: sending ? null : () => Navigator.pop(context),
          child: Text(tr('Cancelar')),
        ),
        FilledButton(
          onPressed:
              !sending && reflection.length >= 12 && reflection.length <= 300
              ? save
              : null,
          child: Text(tr(sending ? 'Guardando…' : 'Completar misión')),
        ),
      ],
    ),
  );
}

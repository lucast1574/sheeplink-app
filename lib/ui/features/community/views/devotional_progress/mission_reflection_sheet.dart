import 'package:flutter/material.dart';

import '../../../../../data/services/api_client.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/theme/app_theme.dart';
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
) => showModalBottomSheet<void>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  requestFocus: false,
  backgroundColor: AppTheme.paper,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  clipBehavior: Clip.antiAlias,
  builder: (_) =>
      _MissionReflectionSheet(prompt: _prompts[key]!, onSave: onSave),
);

class _MissionReflectionSheet extends StatefulWidget {
  const _MissionReflectionSheet({required this.prompt, required this.onSave});

  final String prompt;
  final Future<void> Function(String) onSave;

  @override
  State<_MissionReflectionSheet> createState() =>
      _MissionReflectionSheetState();
}

class _MissionReflectionSheetState extends State<_MissionReflectionSheet> {
  String reflection = '';
  String? error;
  bool sending = false;

  Future<void> save() async {
    FocusScope.of(context).unfocus();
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
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        minimum: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Flexible(
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: const EdgeInsets.only(top: 24, bottom: 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Semantics(
                      header: true,
                      child: Text(
                        tr(widget.prompt),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      minLines: 3,
                      maxLines: 3,
                      maxLength: 300,
                      readOnly: sending,
                      textInputAction: TextInputAction.done,
                      textCapitalization: TextCapitalization.sentences,
                      onTapOutside: (_) => FocusScope.of(context).unfocus(),
                      onChanged: (value) =>
                          setState(() => reflection = value.trim()),
                      decoration: InputDecoration(
                        labelText: tr('Reflexión personal'),
                        floatingLabelBehavior: FloatingLabelBehavior.never,
                        counterText: '',
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      tr('Privada · Mínimo 12 caracteres'),
                      style: Theme.of(
                        context,
                      ).textTheme.bodySmall?.copyWith(color: AppTheme.muted),
                    ),
                    if (error case final message?) ...[
                      const SizedBox(height: 12),
                      FeedbackPanel(message, error: true),
                    ],
                  ],
                ),
              ),
            ),
            OverflowBar(
              alignment: MainAxisAlignment.spaceBetween,
              spacing: 8,
              overflowSpacing: 8,
              children: [
                TextButton(
                  onPressed: sending ? null : () => Navigator.pop(context),
                  child: Text(tr('Cancelar')),
                ),
                FilledButton(
                  onPressed:
                      !sending &&
                          reflection.length >= 12 &&
                          reflection.length <= 300
                      ? save
                      : null,
                  child: Text(tr(sending ? 'Guardando…' : 'Completar misión')),
                ),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

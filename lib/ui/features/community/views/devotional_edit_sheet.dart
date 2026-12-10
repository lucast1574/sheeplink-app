import 'package:flutter/material.dart';

import '../../../../data/services/api_client.dart';
import '../../../../domain/models/devotional_journal.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback_panel.dart';
import 'devotional_fields.dart';

Future<void> editDevotionalSheet(
  BuildContext context,
  DevotionalJournal entry,
  Future<void> Function(String reading, String reflection) onSave,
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
  builder: (_) => _DevotionalEditSheet(entry: entry, onSave: onSave),
);

class _DevotionalEditSheet extends StatefulWidget {
  const _DevotionalEditSheet({required this.entry, required this.onSave});

  final DevotionalJournal entry;
  final Future<void> Function(String reading, String reflection) onSave;

  @override
  State<_DevotionalEditSheet> createState() => _DevotionalEditSheetState();
}

class _DevotionalEditSheetState extends State<_DevotionalEditSheet> {
  late final reading = TextEditingController(text: widget.entry.reading);
  late final reflection = TextEditingController(text: widget.entry.reflection);
  late final draft = Listenable.merge([reading, reflection]);
  bool sending = false;
  String? error;

  bool get dirty =>
      reading.text.trim() != widget.entry.reading ||
      reflection.text.trim() != widget.entry.reflection;

  Future<void> cancel() async {
    if (sending) return;
    FocusScope.of(context).unfocus();
    if (dirty &&
        !await confirmDiscard(
          context,
          message: tr('Se perderán los cambios de este devocional.'),
        )) {
      return;
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> save() async {
    if (sending) return;
    FocusScope.of(context).unfocus();
    setState(() {
      sending = true;
      error = null;
    });
    try {
      await widget.onSave(reading.text.trim(), reflection.text.trim());
      if (mounted) Navigator.of(context).pop();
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
  void dispose() {
    reading.dispose();
    reflection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: FractionallySizedBox(
        heightFactor: keyboard == 0 ? 0.56 : 1,
        child: SafeArea(
          top: false,
          minimum: const EdgeInsets.fromLTRB(24, 16, 24, 16),
          child: ListenableBuilder(
            listenable: draft,
            builder: (context, _) => PopScope(
              canPop: !sending && !dirty && keyboard == 0,
              onPopInvokedWithResult: (didPop, _) {
                if (didPop || sending) return;
                if (keyboard > 0) {
                  FocusScope.of(context).unfocus();
                } else {
                  cancel();
                }
              },
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      tr('Editar devocional'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      keyboardDismissBehavior:
                          ScrollViewKeyboardDismissBehavior.onDrag,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          DevotionalFields(
                            reading: reading,
                            reflection: reflection,
                            enabled: !sending,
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
                        onPressed: sending ? null : cancel,
                        child: Text(tr('Cancelar')),
                      ),
                      FilledButton(
                        onPressed:
                            !sending &&
                                dirty &&
                                reading.text.trim().isNotEmpty &&
                                reflection.text.trim().isNotEmpty
                            ? save
                            : null,
                        child: Text(
                          tr(sending ? 'Guardando…' : 'Guardar cambios'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

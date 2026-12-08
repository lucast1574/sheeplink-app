import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../../../core/widgets/person_picker.dart';

typedef PlannerActivityFields = ({
  String title,
  int minutes,
  String? memberId,
  String notes,
  bool habitual,
});

class PlannerActivityEditor extends StatefulWidget {
  const PlannerActivityEditor({
    super.key,
    required this.people,
    required this.editable,
    required this.date,
    this.initial,
  });

  final Map<String, String> people;
  final bool editable;
  final DateTime date;
  final PlannerActivityFields? initial;

  @override
  State<PlannerActivityEditor> createState() => _PlannerActivityEditorState();
}

class _PlannerActivityEditorState extends State<PlannerActivityEditor> {
  final form = GlobalKey<FormState>();
  late String title = widget.initial?.title ?? '';
  late String minutes = (widget.initial?.minutes ?? 10).toString();
  late String notes = widget.initial?.notes ?? '';
  late String? memberId = widget.initial?.memberId;
  late bool habitual = widget.initial?.habitual ?? false;

  bool get dirty =>
      title != (widget.initial?.title ?? '') ||
      int.tryParse(minutes) != (widget.initial?.minutes ?? 10) ||
      notes != (widget.initial?.notes ?? '') ||
      memberId != widget.initial?.memberId ||
      habitual != (widget.initial?.habitual ?? false);

  void save() {
    if (!form.currentState!.validate()) return;
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.pop<PlannerActivityFields>(context, (
      title: title.trim(),
      minutes: int.parse(minutes),
      memberId: memberId,
      notes: notes.trim(),
      habitual: habitual,
    ));
  }

  @override
  Widget build(BuildContext context) {
    final creating = widget.initial == null;
    return PopScope<PlannerActivityFields>(
      canPop: !dirty,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop || !dirty) return;
        FocusManager.instance.primaryFocus?.unfocus();
        if (await confirmDiscard(context) && context.mounted) {
          Navigator.pop<PlannerActivityFields>(context);
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(
            tr(
              creating
                  ? 'Nueva actividad'
                  : widget.editable
                  ? 'Editar actividad'
                  : 'Detalle de actividad',
            ),
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Form(
                key: form,
                onChanged: () => setState(() {}),
                child: Column(
                  children: [
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.all(20),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          Text(
                            tr('Datos de la actividad'),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (creating) ...[
                            const SizedBox(height: 8),
                            Text(
                              tr('Se añadirá al plan del {{p0}}.', {
                                'p0': displayDate(widget.date),
                              }),
                            ),
                          ],
                          const SizedBox(height: 20),
                          Text(tr('Nombre de la actividad')),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('planner-activity-name'),
                            initialValue: title,
                            readOnly: !widget.editable,
                            maxLength: 150,
                            textInputAction: TextInputAction.next,
                            onChanged: (value) => title = value,
                            onTapOutside: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            validator: (value) => (value ?? '').trim().isEmpty
                                ? tr('Escribe un título para la actividad.')
                                : null,
                            decoration: InputDecoration(
                              counterText: '',
                              hintText: tr('Nombre de la actividad'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(tr('Duración')),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('planner-activity-minutes'),
                            initialValue: minutes,
                            readOnly: !widget.editable,
                            keyboardType: TextInputType.number,
                            inputFormatters: [
                              FilteringTextInputFormatter.digitsOnly,
                            ],
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            onTapOutside: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            onChanged: (value) => minutes = value,
                            validator: (value) {
                              final number = int.tryParse(value ?? '');
                              return number == null ||
                                      number < 1 ||
                                      number > 480
                                  ? tr(
                                      'La duración debe estar entre 1 y 480 minutos.',
                                    )
                                  : null;
                            },
                            decoration: InputDecoration(suffixText: tr('min')),
                          ),
                          const SizedBox(height: 16),
                          Text(tr('Responsable (opcional)')),
                          const SizedBox(height: 8),
                          PersonPicker(
                            label: tr('Responsable'),
                            options: widget.people,
                            value: memberId,
                            onChanged: widget.editable
                                ? (value) => setState(
                                    () =>
                                        memberId = value.isEmpty ? null : value,
                                  )
                                : null,
                          ),
                          const SizedBox(height: 16),
                          Text(tr('Indicaciones (opcional)')),
                          const SizedBox(height: 8),
                          TextFormField(
                            key: const ValueKey('planner-activity-notes'),
                            initialValue: notes,
                            readOnly: !widget.editable,
                            minLines: 2,
                            maxLines: 5,
                            maxLength: 1000,
                            textInputAction: TextInputAction.done,
                            onFieldSubmitted: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            onTapOutside: (_) =>
                                FocusManager.instance.primaryFocus?.unfocus(),
                            onChanged: (value) => notes = value,
                            decoration: InputDecoration(
                              hintText: tr('Indicaciones para el responsable'),
                              counterText: '',
                            ),
                          ),
                          if (creating) ...[
                            const SizedBox(height: 16),
                            Text(tr('¿Dónde usarla?')),
                            const SizedBox(height: 8),
                            RadioGroup<bool>(
                              groupValue: habitual,
                              onChanged: (value) =>
                                  setState(() => habitual = value ?? false),
                              child: Column(
                                children: [
                                  for (final (value, label) in [
                                    (false, 'Solo en este encuentro'),
                                    (true, 'También en actividades habituales'),
                                  ]) ...[
                                    RadioListTile<bool>(
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      tileColor: habitual == value
                                          ? AppTheme.leaf
                                          : AppTheme.surface,
                                      value: value,
                                      title: Text(tr(label)),
                                    ),
                                    const SizedBox(height: 8),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    if (widget.editable)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            onPressed: save,
                            child: Text(
                              tr(
                                creating
                                    ? 'Añadir al plan'
                                    : 'Guardar actividad',
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

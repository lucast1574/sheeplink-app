import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../data/services/api_client.dart';
import '../../../../l10n/locale.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../../../core/widgets/modal_draft_guard.dart';
import '../../community/view_models/community_view_model.dart';

Future<void> showContactSheet(BuildContext context, CommunityViewModel model) {
  FocusManager.instance.primaryFocus?.unfocus();
  return showAppSheet<void>(
    context: context,
    isDismissible: false,
    builder: (_) => _ContactSheet(model),
  );
}

class _ContactSheet extends StatefulWidget {
  const _ContactSheet(this.model);
  final CommunityViewModel model;

  @override
  State<_ContactSheet> createState() => _ContactSheetState();
}

class _ContactSheetState extends State<_ContactSheet> {
  late final original = widget.model.personal;
  late String phone = original.phone;
  late DateTime? birthday = original.birthday;
  bool saving = false;
  String? error;

  bool get phoneChanged => phone.trim() != original.phone;
  bool get birthdayChanged => !DateUtils.isSameDay(original.birthday, birthday);
  bool get dirty => phoneChanged || birthdayChanged;

  Future<void> pickDate() async {
    FocusScope.of(context).unfocus();
    final today = DateTime.now();
    final first = DateTime(1900);
    final selected = await showDatePicker(
      context: context,
      firstDate: first,
      lastDate: today,
      initialDate:
          birthday != null &&
              !birthday!.isBefore(first) &&
              !birthday!.isAfter(today)
          ? birthday
          : DateTime(today.year - 20, today.month, today.day),
      initialDatePickerMode: DatePickerMode.year,
      builder: (_, dialog) => SwipeToCloseModal(child: dialog!),
    );
    if (mounted && selected != null) setState(() => birthday = selected);
  }

  Future<void> save() async {
    if (saving || !dirty) return;
    FocusScope.of(context).unfocus();
    final number = phone.trim();
    if (phoneChanged &&
        number.isNotEmpty &&
        (!RegExp(r'^\+?[\d ().-]+$').hasMatch(number) ||
            number.replaceAll(RegExp(r'\D'), '').length < 5)) {
      setState(() => error = tr('Escribe un teléfono válido'));
      return;
    }
    setState(() {
      saving = true;
      error = null;
    });
    try {
      final date = birthday?.toIso8601String().split('T').first ?? '';
      await widget.model.updateContact(
        phone: phoneChanged ? number : null,
        birthday: birthdayChanged ? date : null,
      );
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          saving = false;
          error = friendlyError(e);
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => ModalDraftGuard(
    dirty: dirty,
    saving: saving,
    builder: (cancel) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        padding: EdgeInsets.fromLTRB(
          24,
          12,
          24,
          20 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Editar mis datos'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 24),
            TextFormField(
              initialValue: original.phone,
              enabled: !saving,
              decoration: InputDecoration(
                labelText: tr('Teléfono'),
                counterText: '',
              ),
              keyboardType: TextInputType.phone,
              autofillHints: const [AutofillHints.telephoneNumber],
              maxLength: 30,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              onFieldSubmitted: (_) => FocusScope.of(context).unfocus(),
              onChanged: (v) => setState(() {
                phone = v;
                error = null;
              }),
            ),
            const SizedBox(height: 20),
            Text(tr('Cumpleaños (opcional)')),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    icon: const AppIcon(Symbol.calendar, size: 20),
                    onPressed: saving ? null : pickDate,
                    label: Text(
                      birthday == null
                          ? tr('Elegir cumpleaños')
                          : DateFormat.yMMMd(appLocale).format(birthday!),
                    ),
                  ),
                ),
                if (birthday != null)
                  IconButton(
                    tooltip: tr('Quitar cumpleaños'),
                    onPressed: saving
                        ? null
                        : () => setState(() => birthday = null),
                    icon: const AppIcon(Symbol.close),
                  ),
              ],
            ),
            if (error != null) ...[
              const SizedBox(height: 16),
              FeedbackPanel(error!, error: true),
            ],
            const SizedBox(height: 24),
            FilledButton(
              onPressed: saving || !dirty ? null : save,
              child: Text(tr(saving ? 'Un momento…' : 'Guardar cambios')),
            ),
            const SizedBox(height: 8),
            TextButton(onPressed: cancel, child: Text(tr('Cancelar'))),
          ],
        ),
      ),
    ),
  );
}

import '../../../../l10n/locale.dart';
import 'package:flutter/material.dart';
import 'package:timezone/timezone.dart' as tz;
import 'package:intl/intl.dart';
import '../../../../domain/models/personal_profile.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';
import '../../../core/widgets/modal_draft_guard.dart';

class ServiceSection extends StatelessWidget {
  const ServiceSection({
    super.key,
    required this.assignments,
    this.busy = false,
    this.onAccept,
    this.onDecline,
  });
  final List<ServiceAssignment> assignments;
  final bool busy;
  final Future<void> Function(ServiceAssignment shift)? onAccept;
  final Future<void> Function(ServiceAssignment shift, String? reason)?
  onDecline;

  Future<void> _confirmAbsence(
    BuildContext context,
    ServiceAssignment shift,
  ) async {
    var draft = '';
    final reason = await showAppDialog<String?>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => ModalDraftGuard(
          dirty: draft.isNotEmpty,
          saving: false,
          builder: (cancel) => AlertDialog(
            title: Text(tr("Reportar ausencia")),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${shift.ministry} · ${shift.time}'),
                const SizedBox(height: 12),
                TextField(
                  onChanged: (value) => update(() => draft = value.trim()),
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  textInputAction: TextInputAction.done,
                  maxLength: 200,
                  decoration: InputDecoration(
                    labelText: tr("Motivo (opcional)"),
                    hintText: 'Ej. Viaje o tema familiar',
                  ),
                ),
              ],
            ),
            actions: [
              TextButton(onPressed: cancel, child: Text(tr("Cancelar"))),
              FilledButton(
                onPressed: () => Navigator.pop(context, draft),
                child: Text(tr("Confirmar ausencia")),
              ),
            ],
          ),
        ),
      ),
    );
    if (reason != null && onDecline != null) {
      await onDecline!(shift, reason.isEmpty ? null : reason);
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final upcoming =
        assignments
            .where(
              (s) =>
                  !s.blocked &&
                  s.confirmation != 'DECLINED' &&
                  s.startsAt.add(const Duration(hours: 3)).isAfter(now),
            )
            .toList()
          ..sort((a, b) => a.startsAt.compareTo(b.startsAt));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const AppIcon(Symbol.calendar, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                tr("Tu servicio"),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (upcoming.isEmpty)
          Text(
            tr(
              "No tienes turnos próximos asignados. Cuando tu líder programe uno, aparecerá aquí.",
            ),
          ),
        for (final shift in upcoming.take(3))
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: AppTheme.surface,
              borderRadius: BorderRadius.circular(18),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  DateUtils.isSameDay(
                        shift.startsAt,
                        tz.TZDateTime.from(now, shift.startsAt.location),
                      )
                      ? (shift.confirmed
                            ? tr("Hoy te toca servir")
                            : tr("Asignación de hoy"))
                      : '${DateFormat.MMMMEEEEd(appLocale).format(shift.startsAt)} · ${shift.time}',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  shift.ministry,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                Text(
                  '${shift.role.isEmpty ? tr("Servicio") : shift.role} · ${shift.time}',
                ),
                if (!shift.confirmed)
                  Padding(
                    padding: EdgeInsets.only(top: 6),
                    child: Text(
                      tr(
                        "Asignación pendiente de confirmar. Aún no genera recordatorios.",
                      ),
                    ),
                  ),
                if (shift.shiftId.isNotEmpty &&
                    (onAccept != null || onDecline != null)) ...[
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      if (!shift.confirmed && onAccept != null)
                        FilledButton(
                          onPressed: busy ? null : () => onAccept!(shift),
                          child: Text(tr("Aceptar")),
                        ),
                      if (onDecline != null)
                        OutlinedButton(
                          onPressed: busy
                              ? null
                              : () => _confirmAbsence(context, shift),
                          child: Text(tr("No puedo asistir")),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
      ],
    );
  }
}

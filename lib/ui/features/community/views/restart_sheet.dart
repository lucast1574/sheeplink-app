import 'package:flutter/material.dart';

import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/app_modal.dart';

enum RestartAction { restart, recover }

enum RestartStep { start, completed, save }

Future<RestartAction?> showRestartSheet(
  BuildContext context,
  RestartStep step,
) {
  FocusScope.of(context).unfocus();
  final saving = step == RestartStep.save;
  final message = switch (step) {
    RestartStep.start => tr(
      'Puedes recuperar tu racha anterior hasta que guardes el devocional de hoy. Lo que ya escribiste se conserva.',
    ),
    RestartStep.completed => tr(
      'Ya guardaste el devocional de hoy. Si continúas, perderás la opción de recuperar tu racha anterior.',
    ),
    RestartStep.save => tr(
      'Al guardar empezarás con 1 día. Ya no podrás recuperar la racha anterior. Se recalculará tu puesto y podrías salir del Top 10.',
    ),
  };
  return showAppSheet<RestartAction>(
    context: context,
    builder: (context) => SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 20),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            minHeight: (MediaQuery.sizeOf(context).height * .5 - 60).clamp(
              280,
              400,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const CircleAvatar(
                    radius: 26,
                    backgroundColor: AppTheme.leaf,
                    child: AppIcon(
                      Symbol.flame,
                      color: AppTheme.forest,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    saving
                        ? tr('¿Iniciar una nueva racha?')
                        : tr('¿Empezar una nueva racha?'),
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      height: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    message,
                    style: const TextStyle(
                      fontSize: 16,
                      height: 1.45,
                      color: AppTheme.muted,
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.only(top: 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      onPressed: () =>
                          Navigator.pop(context, RestartAction.restart),
                      child: Text(
                        saving
                            ? tr('Guardar e iniciar racha')
                            : tr('Empezar de cero'),
                      ),
                    ),
                    if (saving) ...[
                      const SizedBox(height: 12),
                      OutlinedButton(
                        onPressed: () =>
                            Navigator.pop(context, RestartAction.recover),
                        child: Text(tr('Recuperar mi racha')),
                      ),
                    ],
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () => Navigator.pop(context),
                      child: Text(
                        saving ? tr('Volver a editar') : tr('Cancelar'),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

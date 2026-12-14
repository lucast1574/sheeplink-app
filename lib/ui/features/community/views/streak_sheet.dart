import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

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
  return _showStreakSheet<RestartAction>(
    context,
    title: saving
        ? tr('¿Iniciar una nueva racha?')
        : tr('¿Empezar una nueva racha?'),
    message: message,
    actions: (context) => [
      FilledButton(
        onPressed: () => Navigator.pop(context, RestartAction.restart),
        child: Text(
          saving ? tr('Guardar e iniciar racha') : tr('Empezar de cero'),
        ),
      ),
      if (saving) ...[
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: () => Navigator.pop(context, RestartAction.recover),
          child: Text(tr('Recuperar mi racha')),
        ),
      ],
    ],
    cancel: saving ? tr('Volver a editar') : tr('Cancelar'),
  );
}

Future<ProductDetails?> showRecoverySheet(
  BuildContext context,
  Future<ProductDetails?> product,
) => _showStreakSheet<ProductDetails>(
  context,
  title: tr('Retoma tu racha'),
  message: tr(
    'Sabemos que tu racha es importante para ti. Cada día refleja el tiempo que dedicaste a tu devocional.',
  ),
  actions: (context) => [
    FutureBuilder<ProductDetails?>(
      future: product,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return FilledButton(onPressed: null, child: Text(tr('Un momento…')));
        }
        final item = snapshot.data;
        if (item == null) {
          return Text(
            tr('El pago para recuperar la racha aún no está disponible.'),
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr(
                'Un solo pago cubre todo el periodo. Para recuperar tu racha, completa los devocionales pendientes después de pagar.',
              ),
              style: const TextStyle(fontSize: 15, height: 1.4),
            ),
            const SizedBox(height: 16),
            FilledButton(
              onPressed: () => Navigator.pop(context, item),
              child: Text(
                tr('Recuperar por {{p0}}', {'p0': item.price}),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        );
      },
    ),
  ],
  cancel: tr('Ahora no'),
);

Future<T?> _showStreakSheet<T>(
  BuildContext context, {
  required String title,
  required String message,
  required List<Widget> Function(BuildContext) actions,
  required String cancel,
}) => showAppSheet<T>(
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
                  title,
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
                  ...actions(context),
                  const SizedBox(height: 8),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(cancel),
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

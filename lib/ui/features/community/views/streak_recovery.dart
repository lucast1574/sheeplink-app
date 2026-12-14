import 'dart:async';

import 'package:flutter/material.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:intl/intl.dart';

import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/streak_store.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import 'devotional_edit_sheet.dart';
import 'restart_sheet.dart';

class StreakRecovery extends StatefulWidget {
  const StreakRecovery({
    super.key,
    required this.store,
    required this.repository,
    required this.refresh,
    required this.form,
    required this.save,
    required this.completedToday,
    required this.saving,
  });
  final Widget Function(VoidCallback? onSave, {bool showStreak}) form;
  final VoidCallback save;
  final bool completedToday;
  final bool saving;
  final StreakStore store;
  final CommunityRepository repository;
  final Future<void> Function() refresh;

  @override
  State<StreakRecovery> createState() => _StreakRecoveryState();
}

enum _Activity { idle, working, awaitingApproval }

class _StreakRecoveryState extends State<StreakRecovery> {
  RecoveryOffer? offer;
  ProductDetails? product;
  PurchaseDetails? retry;
  bool delivered = false;
  _Activity activity = _Activity.idle;
  bool failed = false;
  bool startOver = false;
  bool get disabled => activity != _Activity.idle || widget.saving;
  Timer? checkout;
  int generation = 0;
  late final StreamSubscription<PurchaseDetails> subscription;

  @override
  void initState() {
    super.initState();
    subscription = widget.store.updates.listen(
      _purchase,
      onError: (_) => _fail(),
    );
    unawaited(_load());
    unawaited(widget.store.resume().catchError((Object _) => _fail()));
  }

  @override
  void didUpdateWidget(StreakRecovery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (startOver && !oldWidget.completedToday && widget.completedToday) {
      unawaited(_restart());
    }
  }

  @override
  void dispose() {
    checkout?.cancel();
    unawaited(subscription.cancel());
    super.dispose();
  }

  void _fail() {
    checkout?.cancel();
    if (mounted) {
      setState(() {
        activity = _Activity.idle;
        failed = true;
      });
    }
  }

  Future<void> _load() async {
    final request = ++generation;
    try {
      final next = await widget.store.offer();
      if (!mounted || request != generation) return;
      setState(() {
        delivered = false;
        offer = next;
        if (next is! RecoveryPrice) startOver = false;
        failed = false;
      });
      if (next is RecoveryPrice && product == null) {
        final item = await widget.store.product();
        if (mounted && request == generation) {
          setState(() {
            product = item;
            failed = item == null;
          });
        }
      }
    } catch (_) {
      if (request == generation) _fail();
    }
  }

  Future<void> _purchase(PurchaseDetails purchase) async {
    if (!mounted) return;
    if (purchase.productID.isEmpty &&
        checkout?.isActive != true &&
        activity != _Activity.awaitingApproval) {
      return;
    }
    checkout?.cancel();
    switch (purchase.status) {
      case PurchaseStatus.pending:
        setState(() => activity = _Activity.awaitingApproval);
        return;
      case PurchaseStatus.canceled:
      case PurchaseStatus.error:
        setState(() {
          activity = _Activity.idle;
          failed = purchase.status == PurchaseStatus.error;
        });
        return;
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        setState(() {
          activity = _Activity.working;
          startOver = false;
          retry = purchase;
        });
        try {
          await widget.store.redeem(purchase);
          if (!mounted) return;
          delivered = true;
          retry = null;
          await _updated();
        } catch (_) {
          _fail();
        }
    }
  }

  Future<void> _updated() async {
    await Future.wait([_load(), widget.refresh()]);
    if (mounted) setState(() => activity = _Activity.idle);
  }

  Future<void> _confirmRestart(RecoveryPrice current) async {
    final confirmed = await showRestartSheet(
      context,
      widget.completedToday ? RestartStep.completed : RestartStep.start,
    );
    if (!mounted ||
        confirmed != RestartAction.restart ||
        current != offer ||
        disabled ||
        retry != null) {
      return;
    }
    setState(() => startOver = true);
    if (widget.completedToday) await _restart();
  }

  Future<void> _confirmSave(RecoveryPrice current) async {
    final result = await showRestartSheet(context, RestartStep.save);
    if (!mounted ||
        disabled ||
        offer != current ||
        !startOver ||
        retry != null ||
        delivered) {
      return;
    }
    if (result == RestartAction.restart) widget.save();
    if (result == RestartAction.recover) setState(() => startOver = false);
  }

  Future<void> _restart() async {
    final current = offer;
    if (current is! RecoveryPrice) return;
    setState(() {
      activity = _Activity.working;
      failed = false;
    });
    try {
      await widget.store.restart(current);
      if (mounted && current == offer && startOver) {
        setState(() {
          offer = null;
          activity = _Activity.idle;
          startOver = false;
        });
      }
    } catch (_) {
      _fail();
    }
  }

  Future<void> _checkout(ProductDetails item, RecoveryPrice current) async {
    // A successful launch alone does not guarantee a store callback.
    final timeout = Timer(const Duration(minutes: 2), _fail);
    checkout = timeout;
    try {
      final launched = await widget.store.buy(item, current);
      if (!launched && timeout.isActive) _fail();
    } catch (_) {
      if (timeout.isActive) _fail();
    }
  }

  Future<void> _act(RecoveryOffer current) async {
    FocusScope.of(context).unfocus();
    setState(() {
      activity = _Activity.working;
      failed = false;
    });
    try {
      if (retry case final purchase?) return await _purchase(purchase);
      if (delivered) return await _updated();
      if (current is RecoveryPrice) {
        if (product == null) {
          await _load();
        } else if (await widget.store.offer() case RecoveryPrice(
          :final token,
        ) when token == current.token) {
          if (!mounted ||
              offer != current ||
              (startOver && widget.completedToday)) {
            return;
          }
          await _checkout(product!, current);
          return;
        } else {
          await _updated();
        }
      } else if (current is PendingEntry) {
        final entry = await widget.repository.devotionalJournal(current.day);
        if (!mounted) return;
        if (!entry.hasEntry) {
          await editDevotionalSheet(
            context,
            entry,
            (reading, reflection) =>
                widget.repository.saveDevotional(entry, reading, reflection),
          );
        }
        if (mounted) await _updated();
      }
      if (mounted) setState(() => activity = _Activity.idle);
    } catch (_) {
      _fail();
    }
  }

  VoidCallback? _saveAction(RecoveryOffer current) {
    if (disabled || retry != null || delivered) return null;
    if (current is! RecoveryPrice) return widget.save;
    if (startOver) return () => _confirmSave(current);
    return () => _confirmRestart(current);
  }

  @override
  Widget build(BuildContext context) {
    final current = offer;
    if (current == null) return widget.form(widget.save);
    final committing = startOver && widget.completedToday;
    final action = switch (activity) {
      _Activity.awaitingApproval => tr('Pago pendiente de aprobación'),
      _Activity.working => tr('Un momento…'),
      _ when committing || delivered || retry != null => tr('Reintentar'),
      _ when current is PendingEntry => tr('Completar devocional'),
      _ when product == null => tr('Consultar precio'),
      _ => '${tr('Recuperar mi racha')} · ${product!.price}',
    };
    final VoidCallback? onPressed = disabled
        ? null
        : committing
        ? _restart
        : () => _act(current);
    final label = Text(action, textAlign: TextAlign.center);
    final controls = [
      if (failed) ...[
        Text(tr('No pudimos completar la acción. Inténtalo de nuevo.')),
        const SizedBox(height: 8),
      ],
      if (startOver)
        OutlinedButton(onPressed: onPressed, child: label)
      else
        FilledButton(onPressed: onPressed, child: label),
    ];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!startOver) _card(context, current, controls),
        if (startOver && !committing) ...[
          Row(
            children: [
              const AppIcon(Symbol.flame, color: AppTheme.forest),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  tr('Tu racha se interrumpió'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
        ],
        widget.form(_saveAction(current), showStreak: committing),
        if (startOver) ...[
          const SizedBox(height: 16),
          if (!committing &&
              current is RecoveryPrice &&
              retry == null &&
              !delivered)
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
              child: Text(
                tr(
                  'Aún puedes recuperar tu racha anterior hasta que guardes este devocional.',
                ),
              ),
            ),
          ...controls,
        ],
      ],
    );
  }

  Widget _card(
    BuildContext context,
    RecoveryOffer current,
    List<Widget> controls,
  ) {
    final format = DateFormat.yMMMd(appLocale);
    final dates = switch (current) {
      PendingEntry(:final day) => format.format(day),
      RecoveryPrice(:final start, :final end) =>
        start == end
            ? format.format(DateTime.parse(start))
            : '${format.format(DateTime.parse(start))} – ${format.format(DateTime.parse(end))}',
    };
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: AppTheme.leaf,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  const AppIcon(Symbol.flame, color: AppTheme.forest),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      current is PendingEntry
                          ? tr('Recuperación pagada')
                          : tr('Tu racha se interrumpió'),
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(dates),
              if (current is RecoveryPrice) ...[
                if (current.previousDays case final days?)
                  Text(
                    days == 1
                        ? tr('1 día de racha')
                        : tr('{{p0}} días de racha', {'p0': days}),
                  ),
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Un solo pago cubre todo el periodo. Solo cuentan los devocionales completos.',
                  ),
                ),
              ],
              if (current.remaining > 0)
                Text('${tr('Pendientes')} · ${current.remaining}'),
              const SizedBox(height: 16),
              ...controls,
              if (current is RecoveryPrice && !delivered && retry == null)
                TextButton(
                  onPressed: disabled ? null : () => _confirmRestart(current),
                  child: Text(tr('Empezar de cero gratis')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

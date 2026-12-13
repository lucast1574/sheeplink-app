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

class StreakRecovery extends StatefulWidget {
  const StreakRecovery({
    super.key,
    required this.store,
    required this.repository,
    required this.refresh,
  });
  final StreakStore store;
  final CommunityRepository repository;
  final Future<void> Function() refresh;

  @override
  State<StreakRecovery> createState() => _StreakRecoveryState();
}

class _StreakRecoveryState extends State<StreakRecovery> {
  RecoveryOffer? offer;
  ProductDetails? product;
  PurchaseDetails? retry;
  bool delivered = false;
  bool busy = false;
  bool failed = false;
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
  void dispose() {
    unawaited(subscription.cancel());
    super.dispose();
  }

  void _fail() {
    if (mounted) {
      setState(() {
        busy = false;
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
    switch (purchase.status) {
      case PurchaseStatus.pending:
        setState(() => busy = true);
        return;
      case PurchaseStatus.canceled:
      case PurchaseStatus.error:
        setState(() {
          busy = false;
          failed = purchase.status == PurchaseStatus.error;
        });
        return;
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        setState(() {
          busy = true;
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
    if (mounted) setState(() => busy = false);
  }

  Future<void> _act(RecoveryOffer current, {bool restart = false}) async {
    FocusScope.of(context).unfocus();
    setState(() {
      busy = true;
      failed = false;
    });
    try {
      if (retry case final purchase?) return await _purchase(purchase);
      if (delivered) return await _updated();
      if (current is RecoveryPrice) {
        if (restart) {
          await widget.store.restart(current);
          if (mounted) setState(() => offer = null);
        } else if (product == null) {
          await _load();
        } else if (await widget.store.offer() case RecoveryPrice(
          :final token,
        ) when token == current.token) {
          if (!mounted) return;
          if (!await widget.store.buy(product!, current)) _fail();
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
      if (mounted) setState(() => busy = false);
    } catch (_) {
      _fail();
    }
  }

  @override
  Widget build(BuildContext context) {
    final current = offer;
    if (current == null) return const SizedBox.shrink();
    final format = DateFormat.yMMMd(appLocale);
    final dates = switch (current) {
      PendingEntry(:final day) => format.format(day),
      RecoveryPrice(:final start, :final end) =>
        start == end
            ? format.format(DateTime.parse(start))
            : '${format.format(DateTime.parse(start))} – ${format.format(DateTime.parse(end))}',
    };
    final action = busy
        ? tr('Un momento…')
        : delivered || retry != null
        ? tr('Reintentar')
        : current is PendingEntry
        ? tr('Completar devocional')
        : product == null
        ? tr('Consultar precio')
        : '${tr('Recuperar mi racha')} · ${product!.price}';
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
                const SizedBox(height: 8),
                Text(
                  tr(
                    'Un solo pago cubre todo el periodo. Solo cuentan los devocionales completos.',
                  ),
                ),
              ],
              if (current.remaining > 0)
                Text('${tr('Pendientes')} · ${current.remaining}'),
              if (failed) ...[
                const SizedBox(height: 8),
                Text(tr('No pudimos completar la acción. Inténtalo de nuevo.')),
              ],
              const SizedBox(height: 16),
              FilledButton(
                onPressed: busy ? null : () => _act(current),
                child: Text(action, textAlign: TextAlign.center),
              ),
              if (current is RecoveryPrice && !delivered && retry == null)
                TextButton(
                  onPressed: busy ? null : () => _act(current, restart: true),
                  child: Text(tr('Empezar de cero')),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

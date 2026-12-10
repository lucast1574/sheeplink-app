import 'package:flutter/material.dart';

import '../data/services/store_updates.dart';
import '../l10n/locale.dart';
import '../ui/core/widgets/app_icon.dart';

class RequiredUpdateGate extends StatefulWidget {
  const RequiredUpdateGate({
    super.key,
    required this.store,
    required this.child,
  });

  final StoreUpdates store;
  final Widget child;

  @override
  State<RequiredUpdateGate> createState() => _RequiredUpdateGateState();
}

class _RequiredUpdateGateState extends State<RequiredUpdateGate> {
  bool? _required;
  bool _checking = false;
  bool _opening = false;
  bool _launchFailed = false;
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    _check();
  }

  Future<void> _check() async {
    if (_checking || _opening) return;
    _checking = true;
    bool? required;
    try {
      required = await widget.store.updateRequired().timeout(
        const Duration(seconds: 8),
      );
    } catch (_) {
      // Preserve a confirmed requirement if the storefront cannot be reached.
    } finally {
      _checking = false;
    }
    if (mounted) setState(() => _required = required ?? _required ?? false);
  }

  Future<void> _openUpdate() async {
    setState(() {
      _opening = true;
      _launchFailed = false;
    });
    var opened = false;
    try {
      opened = await widget.store.openUpdate();
    } catch (_) {
      // The button remains available to retry.
    }
    if (!mounted) return;
    setState(() {
      _opening = false;
      _launchFailed = !opened;
    });
    await _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final blocked = _required != false;
    return Stack(
      fit: StackFit.expand,
      children: [
        ExcludeFocus(
          excluding: blocked,
          child: Offstage(offstage: blocked, child: widget.child),
        ),
        if (blocked)
          Scaffold(
            body: SafeArea(
              child: _required == null
                  ? const Center(child: CircularProgressIndicator())
                  : Center(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.all(24),
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 420),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: AppIcon(
                                  Symbol.download,
                                  size: 32,
                                  color: Theme.of(context).colorScheme.primary,
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                tr('Actualiza SheepLink'),
                                style: Theme.of(
                                  context,
                                ).textTheme.headlineMedium,
                              ),
                              const SizedBox(height: 8),
                              Text(
                                tr(
                                  'Hay una nueva versión. Instálala para seguir usando la app.',
                                ),
                              ),
                              if (_launchFailed) ...[
                                const SizedBox(height: 12),
                                Text(
                                  tr(
                                    'No se pudo abrir la tienda. Inténtalo de nuevo.',
                                  ),
                                ),
                              ],
                              const SizedBox(height: 24),
                              FilledButton(
                                onPressed: _opening ? null : _openUpdate,
                                child: Text(tr('Actualizar ahora')),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
            ),
          ),
      ],
    );
  }
}

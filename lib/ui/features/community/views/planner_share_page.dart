import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';

typedef SharedPlannerActivity = ({String title, int minutes, String? person});

class PlannerSharePage extends StatefulWidget {
  const PlannerSharePage({
    super.key,
    required this.title,
    required this.subtitle,
    required this.activities,
  });

  final String title, subtitle;
  final List<SharedPlannerActivity> activities;

  @override
  State<PlannerSharePage> createState() => _PlannerSharePageState();
}

class _PlannerSharePageState extends State<PlannerSharePage> {
  final feedback = GlobalKey<ScaffoldMessengerState>();
  bool includeNames = false;

  String? person(SharedPlannerActivity activity) =>
      includeNames ? activity.person : null;

  String get message => [
    widget.title,
    widget.subtitle,
    '',
    for (final activity in widget.activities)
      [
        activity.title,
        tr('{{p0}} min', {'p0': activity.minutes}),
        ?person(activity),
      ].join(' · '),
  ].join('\n');

  void showFeedback(String text) {
    feedback.currentState
      ?..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> copy() async {
    await Clipboard.setData(ClipboardData(text: message));
    if (mounted) showFeedback(tr('Texto copiado.'));
  }

  Future<void> share(BuildContext button) async {
    final box = button.findRenderObject() as RenderBox;
    try {
      final result = await SharePlus.instance.share(
        ShareParams(
          text: message,
          sharePositionOrigin: box.localToGlobal(Offset.zero) & box.size,
        ),
      );
      if (mounted && result.status == ShareResultStatus.unavailable) {
        showFeedback(tr('Puedes copiar el texto para compartirlo.'));
      }
    } catch (_) {
      if (mounted) showFeedback(tr('Puedes copiar el texto para compartirlo.'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final fonts = Theme.of(context).textTheme;
    return ScaffoldMessenger(
      key: feedback,
      child: Scaffold(
        appBar: AppBar(title: Text(tr('Compartir plan'))),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  Text(
                    tr('Vista previa del mensaje'),
                    style: fonts.headlineMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    tr(
                      'Comparte el itinerario del encuentro en WhatsApp o en otra aplicación.',
                    ),
                  ),
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: AppTheme.surface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(widget.title, style: fonts.titleLarge),
                        const SizedBox(height: 4),
                        Text(widget.subtitle, style: fonts.bodyMedium),
                        const SizedBox(height: 12),
                        for (final activity in widget.activities) ...[
                          const Divider(height: 1, color: AppTheme.control),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            minTileHeight: 48,
                            minVerticalPadding: 8,
                            title: Text(
                              activity.title,
                              style: fonts.titleMedium,
                            ),
                            subtitle: switch (person(activity)) {
                              final name? => Text(name),
                              null => null,
                            },
                            trailing: Text(
                              tr('{{p0}} min', {'p0': activity.minutes}),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  CheckboxListTile(
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                    title: Text(tr('Incluir nombres de responsables')),
                    subtitle: Text(
                      tr('Las indicaciones internas quedan fuera del mensaje.'),
                    ),
                    value: includeNames,
                    onChanged: (value) =>
                        setState(() => includeNames = value ?? false),
                  ),
                ],
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          top: false,
          child: Align(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Builder(
                      builder: (button) => FilledButton.icon(
                        icon: const AppIcon(
                          Symbol.share,
                          color: Colors.white,
                          size: 20,
                        ),
                        onPressed: () => share(button),
                        label: Text(tr('Compartir por…')),
                      ),
                    ),
                    const SizedBox(height: 8),
                    FilledButton.tonalIcon(
                      style: FilledButton.styleFrom(
                        backgroundColor: AppTheme.surface,
                        foregroundColor: AppTheme.forest,
                      ),
                      icon: const AppIcon(Symbol.copy, size: 18),
                      onPressed: copy,
                      label: Text(tr('Copiar texto')),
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

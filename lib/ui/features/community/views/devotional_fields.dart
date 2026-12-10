import 'package:flutter/material.dart';

import '../../../../l10n/locale.dart';

class DevotionalFields extends StatelessWidget {
  const DevotionalFields({
    super.key,
    required this.reading,
    required this.reflection,
    required this.enabled,
  });

  final TextEditingController reading;
  final TextEditingController reflection;
  final bool enabled;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(tr('Lectura bíblica')),
      const SizedBox(height: 8),
      TextField(
        controller: reading,
        readOnly: !enabled,
        canRequestFocus: enabled,
        decoration: const InputDecoration(hintText: 'Ej. Salmo 23'),
        textInputAction: TextInputAction.next,
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
      ),
      const SizedBox(height: 16),
      Text(tr('Mi reflexión')),
      const SizedBox(height: 8),
      TextField(
        controller: reflection,
        readOnly: !enabled,
        canRequestFocus: enabled,
        minLines: 4,
        maxLines: 10,
        textInputAction: TextInputAction.done,
        onSubmitted: (_) => FocusScope.of(context).unfocus(),
        onTapOutside: (_) => FocusScope.of(context).unfocus(),
        decoration: InputDecoration(
          hintText: tr('¿Qué te dejó la lectura de hoy?'),
        ),
      ),
    ],
  );
}

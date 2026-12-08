import 'package:flutter/material.dart';

import '../../../../l10n/locale.dart';
import '../../../core/widgets/app_icon.dart';

/// Secondary course screens share the same back action and reading width.
class CoursePage extends StatelessWidget {
  const CoursePage({
    super.key,
    required this.title,
    required this.body,
    this.bottomNavigationBar,
  });
  final String title;
  final Widget body;
  final Widget? bottomNavigationBar;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(title),
      leading: IconButton(
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const RotatedBox(quarterTurns: 2, child: AppIcon(Symbol.arrow)),
      ),
    ),
    bottomNavigationBar: bottomNavigationBar,
    body: SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: body,
        ),
      ),
    ),
  );
}

void openCoursePage(BuildContext context, String title, Widget body) {
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => CoursePage(title: title, body: body),
    ),
  );
}

String nextCourseClass(Iterable<String> classes) {
  final dates = classes.map(DateTime.tryParse).whereType<DateTime>();
  if (dates.isEmpty) return tr('Sin próxima clase programada');
  return displayDate(dates.first, weekday: true);
}

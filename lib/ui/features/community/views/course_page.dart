import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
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

class CourseTabs extends StatelessWidget {
  const CourseTabs({super.key, required this.controller, required this.labels});

  final TabController controller;
  final List<String> labels;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: TabBar(
      controller: controller,
      onTap: (_) => FocusManager.instance.primaryFocus?.unfocus(),
      indicator: const UnderlineTabIndicator(
        borderSide: BorderSide(color: AppTheme.forest, width: 3),
      ),
      indicatorSize: TabBarIndicatorSize.tab,
      dividerColor: Colors.transparent,
      isScrollable: MediaQuery.textScalerOf(context).scale(14) > 17,
      tabs: [for (final label in labels) Tab(text: tr(label))],
    ),
  );
}

String nextCourseClass(
  Iterable<String> classes, {
  String? time,
  String? location,
}) {
  final next = classes.map(DateTime.tryParse).whereType<DateTime>().firstOrNull;
  if (next == null) return tr('Sin próxima clase programada');
  final clock = time == null ? null : DateTime.tryParse('2000-01-01T$time');
  return [
    displayDate(next, weekday: true),
    if (clock != null) DateFormat.jm(appLocale).format(clock),
    if (location != null && location.trim().isNotEmpty) location,
  ].join(' · ');
}

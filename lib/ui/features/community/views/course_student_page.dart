import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/course_progress.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../../../core/widgets/swipe_tab_view.dart';
import 'course_page.dart';

class CourseStudentPage extends StatelessWidget {
  const CourseStudentPage({
    super.key,
    required this.course,
    required this.classes,
  });

  final CourseProgress course;
  final Iterable<String> classes;

  String format(num value) =>
      NumberFormat.decimalPattern(appLocale).format(value);

  String get average => switch (course.average) {
    final value? => '${format(value)} / 20',
    null => '—',
  };

  String get attendancePercent => switch (course.attendancePercent) {
    final value? => '${format(value)}%',
    null => '—',
  };

  String gradeLabel(CourseEvaluation evaluation) {
    final grade = course.grades[evaluation.id];
    return grade == null
        ? tr('Pendiente de calificar')
        : '${format(grade.score)} / ${format(evaluation.maxScore)}';
  }

  String attendanceLabel(String status) => switch (status) {
    'PRESENT' => tr('Presente'),
    'ABSENT' => tr('Ausente'),
    'EXCUSED' => tr('Justificada'),
    'LATE' => tr('Tardanza'),
    _ => status,
  };

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Builder(
      builder: (context) {
        final tabs = DefaultTabController.of(context);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    course.name,
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    [tr('Alumno'), ?course.instructor].join(' · '),
                    style: const TextStyle(color: AppTheme.muted),
                  ),
                ],
              ),
            ),
            CourseTabs(
              controller: tabs,
              labels: const ['Resumen', 'Notas', 'Asistencia'],
            ),
            Expanded(
              child: SwipeTabView(
                controller: tabs,
                children: [
                  overview(context, tabs),
                  grades(context),
                  attendance(),
                ],
              ),
            ),
          ],
        );
      },
    ),
  );

  Widget overview(BuildContext context, TabController tabs) {
    final text = Theme.of(context).textTheme;
    final evaluations = [
      course.results
          .where((item) => course.grades.containsKey(item.id))
          .lastOrNull,
      course.results
          .where((item) => !course.grades.containsKey(item.id))
          .firstOrNull,
    ].nonNulls;
    final metrics = [
      _CourseMetric(
        label: tr('Promedio actual'),
        value: average,
        onTap: () => tabs.animateTo(1),
      ),
      _CourseMetric(
        label: tr('Asistencia'),
        value: attendancePercent,
        onTap: () => tabs.animateTo(2),
      ),
    ];
    return ListView(
      key: const PageStorageKey('student-overview'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.leaf,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(tr('Próxima clase'), style: text.titleLarge),
              const SizedBox(height: 6),
              Text(
                nextCourseClass(
                  classes,
                  time: course.time,
                  location: course.location,
                ),
                style: text.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        LayoutBuilder(
          builder: (context, constraints) {
            final scaled = MediaQuery.textScalerOf(context).scale(14);
            final columns = constraints.maxWidth >= 280 * (scaled / 14) ? 2 : 1;
            final width = (constraints.maxWidth - (columns - 1) * 12) / columns;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final metric in metrics)
                  SizedBox(width: width, child: metric),
              ],
            );
          },
        ),
        const SizedBox(height: 24),
        Text(tr('Evaluaciones'), style: text.titleLarge),
        const SizedBox(height: 8),
        if (course.results.isEmpty)
          Text(tr('Aún no hay evaluaciones.'))
        else
          for (final evaluation in evaluations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(evaluation.name, style: text.titleMedium),
              subtitle: Text(gradeLabel(evaluation)),
              trailing: const AppIcon(Symbol.arrow, size: 18),
              onTap: () => tabs.animateTo(1),
            ),
        if (course.description.isNotEmpty) ...[
          const SizedBox(height: 24),
          Text(course.description),
        ],
      ],
    );
  }

  Widget grades(BuildContext context) => ListView(
    key: const PageStorageKey('student-grades'),
    padding: const EdgeInsets.all(20),
    children: [
      if (course.average != null) ...[
        _CourseMetric(label: tr('Promedio actual'), value: average),
        const SizedBox(height: 16),
      ],
      if (course.results.isEmpty) Text(tr('Aún no hay evaluaciones.')),
      for (final evaluation in course.results)
        Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                evaluation.name,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 6),
              Text(gradeLabel(evaluation)),
              if (course.grades[evaluation.id]?.comment
                  case final String comment when comment.isNotEmpty) ...[
                const SizedBox(height: 8),
                FeedbackPanel(comment),
              ],
            ],
          ),
        ),
    ],
  );

  Widget attendance() => ListView(
    key: const PageStorageKey('student-attendance'),
    padding: const EdgeInsets.all(20),
    children: [
      if (course.attendancePercent != null) ...[
        _CourseMetric(label: tr('Asistencia'), value: attendancePercent),
        const SizedBox(height: 12),
      ],
      Text(tr('Faltas injustificadas: {{p0}}', {'p0': course.absenceCount})),
      if (course.attendanceBlocked) ...[
        const SizedBox(height: 12),
        FeedbackPanel(tr('Consulta con tu profesor sobre el acceso al curso.')),
      ],
      const SizedBox(height: 16),
      if (course.attendance.isEmpty)
        Text(tr('Aún no hay registros de asistencia.')),
      for (final record in course.attendance)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(displayDate(DateTime.parse(record.date))),
          subtitle: Text(attendanceLabel(record.status)),
        ),
    ],
  );
}

class _CourseMetric extends StatelessWidget {
  const _CourseMetric({required this.label, required this.value, this.onTap});

  final String label, value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: onTap == null ? AppTheme.leaf : AppTheme.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(value, style: Theme.of(context).textTheme.headlineMedium),
            const SizedBox(height: 4),
            Row(
              children: [
                Expanded(child: Text(label)),
                if (onTap != null) const AppIcon(Symbol.arrow, size: 16),
              ],
            ),
          ],
        ),
      ),
    ),
  );
}

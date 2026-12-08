import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../domain/models/course_progress.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/feedback_panel.dart';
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

  String gradeLabel(CourseEvaluation evaluation) {
    final grade = course.grades[evaluation.id];
    return grade == null
        ? tr('Pendiente de calificar')
        : '${format(grade.score)} / ${format(evaluation.maxScore)}';
  }

  String attendanceLabel(String status) => switch (status) {
    'PRESENT' => tr('Presente'),
    'ABSENT' => tr('Ausente'),
    'JUSTIFIED' => tr('Justificada'),
    'LATE' => tr('Tardanza'),
    _ => status,
  };

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 12, 24, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                course.name,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
              const SizedBox(height: 4),
              Text([tr('Alumno'), ?course.instructor].join(' · ')),
            ],
          ),
        ),
        TabBar(
          isScrollable: MediaQuery.textScalerOf(context).scale(14) > 17,
          tabs: [
            Tab(text: tr('Resumen')),
            Tab(text: tr('Notas')),
            Tab(text: tr('Asistencia')),
          ],
        ),
        Expanded(
          child: TabBarView(
            children: [
              ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  Text(
                    tr('Próxima clase'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  Text(nextCourseClass(classes)),
                  if (course.description.isNotEmpty) ...[
                    const SizedBox(height: 24),
                    Text(course.description),
                  ],
                ],
              ),
              ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (course.average case final average?)
                    _CourseMetric(
                      label: tr('Promedio actual'),
                      value: '${format(average)} / 20',
                    ),
                  const SizedBox(height: 16),
                  if (course.results.isEmpty)
                    Text(tr('Aún no hay evaluaciones.')),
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
                              case final String comment
                              when comment.isNotEmpty) ...[
                            const SizedBox(height: 8),
                            FeedbackPanel(comment),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
              ListView(
                padding: const EdgeInsets.all(24),
                children: [
                  if (course.attendancePercent case final percent?)
                    _CourseMetric(
                      label: tr('Asistencia'),
                      value: '${format(percent)}%',
                    ),
                  const SizedBox(height: 12),
                  Text(
                    tr('Faltas injustificadas: {{p0}}', {
                      'p0': course.absenceCount,
                    }),
                  ),
                  if (course.attendanceBlocked) ...[
                    const SizedBox(height: 12),
                    FeedbackPanel(
                      tr('Consulta con tu profesor sobre el acceso al curso.'),
                    ),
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
              ),
            ],
          ),
        ),
      ],
    ),
  );
}

class _CourseMetric extends StatelessWidget {
  const _CourseMetric({required this.label, required this.value});
  final String label, value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      color: AppTheme.leaf,
      borderRadius: BorderRadius.circular(16),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(value, style: Theme.of(context).textTheme.headlineMedium),
        Text(label),
      ],
    ),
  );
}

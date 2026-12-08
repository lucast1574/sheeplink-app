import 'package:flutter/material.dart';

import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/course_progress.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../view_models/community_view_model.dart';
import 'course_attendance.dart';
import 'course_cover.dart';
import 'course_page.dart';
import 'course_student_page.dart';
import 'course_teacher_grades.dart';

class CoursesView extends StatefulWidget {
  const CoursesView({super.key, required this.model, required this.teaches});
  final CommunityViewModel model;
  final bool teaches;

  @override
  State<CoursesView> createState() => _CoursesViewState();
}

class _CoursesViewState extends State<CoursesView> {
  late Future<List<Map<String, dynamic>>> teaching = loadTeaching();

  Future<List<Map<String, dynamic>>> loadTeaching() async {
    final repo = widget.model.repository;
    final session = widget.model.session;
    if (!widget.teaches || repo is! ApiCommunityRepository || session == null) {
      return [];
    }
    try {
      final response = await repo.client.dio.get<List<dynamic>>(
        '/academy/courses',
      );
      return courseRows(response.data)
          .where((course) {
            final leader = course['leaderId'];
            return course['status'] == 'ACTIVE' &&
                (leader is Map ? leader['_id'] : leader) == session.id;
          })
          .map(
            (course) => {
              ...course,
              if (course['coverVersion'] != null)
                'coverUrl':
                    '/course-portal/${course['_id']}/cover?v=${course['coverVersion']}',
            },
          )
          .toList();
    } catch (error) {
      throw friendlyError(error);
    }
  }

  @override
  void didUpdateWidget(covariant CoursesView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.teaches != widget.teaches) teaching = loadTeaching();
  }

  void openTeacher(Map<String, dynamic> course, Iterable<String> classes) {
    final name = course['name'] as String;
    openCoursePage(
      context,
      tr('Cursos'),
      ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        children: [
          Text(name, style: Theme.of(context).textTheme.headlineMedium),
          const SizedBox(height: 8),
          Text(
            [
              tr('Profesor'),
              if (course['groupName'] case final String group) group,
            ].join(' · '),
          ),
          const SizedBox(height: 24),
          DecoratedBox(
            decoration: BoxDecoration(
              color: AppTheme.leaf,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    tr('Próxima clase'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 4),
                  Text(nextCourseClass(classes)),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    icon: const AppIcon(
                      Symbol.calendar,
                      color: Colors.white,
                      size: 20,
                    ),
                    label: Text(tr('Registrar asistencia')),
                    onPressed: () => openCoursePage(
                      context,
                      tr('Asistencia'),
                      ListView(
                        padding: const EdgeInsets.all(20),
                        keyboardDismissBehavior:
                            ScrollViewKeyboardDismissBehavior.onDrag,
                        children: [
                          CourseRoster(model: widget.model, course: course),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          _CourseEntry(
            title: tr('Notas del curso'),
            description: tr('Consulta y registra calificaciones.'),
            icon: Symbol.edit,
            onTap: () => openCoursePage(
              context,
              tr('Notas del curso'),
              CourseTeacherGrades(
                model: widget.model,
                courseId: course['_id'] as String,
                courseName: name,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = widget.model.personal;
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: teaching,
      builder: (context, snapshot) {
        final courses = snapshot.data ?? const [];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              tr('Cursos'),
              style: Theme.of(context).textTheme.headlineLarge,
            ),
            if (widget.teaches) ...[
              const SizedBox(height: 24),
              Text(
                tr('Cursos que enseño'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (snapshot.hasError)
                FeedbackPanel(
                  snapshot.error.toString(),
                  error: true,
                  action: TextButton(
                    onPressed: () => setState(() {
                      teaching = loadTeaching();
                    }),
                    child: Text(tr('Reintentar')),
                  ),
                )
              else if (snapshot.connectionState != ConnectionState.done)
                const LinearProgressIndicator()
              else if (courses.isEmpty)
                Text(tr('No tienes cursos activos asignados como maestro.')),
              for (final course in courses) ...[
                _CourseEntry(
                  title: course['name'] as String,
                  description: nextCourseClass(
                    profile.classesFor(course['_id'] as String),
                  ),
                  cover: CourseCover(
                    key: ValueKey(course['_id']),
                    course: course,
                    model: widget.model,
                  ),
                  onTap: () => openTeacher(
                    course,
                    profile.classesFor(course['_id'] as String),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
            if (!widget.teaches || profile.courses.isNotEmpty) ...[
              const SizedBox(height: 24),
              Text(
                tr('Cursos que estudio'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              if (profile.courses.isEmpty)
                Text(tr('Aún no tienes cursos inscritos.')),
              for (final course in profile.courses) ...[
                _CourseEntry(
                  title: course.name,
                  description: [
                    ?course.instructor,
                    nextCourseClass(profile.classesFor(course.id)),
                  ].join(' · '),
                  icon: Symbol.book,
                  onTap: () => openCoursePage(
                    context,
                    tr('Cursos'),
                    CourseStudentPage(
                      course: course,
                      classes: profile.classesFor(course.id),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ],
        );
      },
    );
  }
}

class _CourseEntry extends StatelessWidget {
  const _CourseEntry({
    required this.title,
    required this.description,
    required this.onTap,
    this.cover,
    this.icon = Symbol.book,
  });

  final String title, description;
  final VoidCallback onTap;
  final Widget? cover;
  final Symbol icon;

  @override
  Widget build(BuildContext context) => Material(
    color: AppTheme.surface,
    borderRadius: BorderRadius.circular(16),
    clipBehavior: Clip.antiAlias,
    child: InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Row(
          children: [
            if (cover case final cover?)
              SizedBox(
                width: 76,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: cover,
                ),
              )
            else
              AppIcon(icon, size: 24, color: AppTheme.forest),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 4),
                  Text(description),
                ],
              ),
            ),
            const SizedBox(width: 12),
            const AppIcon(Symbol.arrow, size: 18),
          ],
        ),
      ),
    ),
  );
}

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/course_progress.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../view_models/community_view_model.dart';
import 'course_attendance.dart';
import 'course_page.dart';
import 'course_teacher_grades.dart';
import 'course_teacher_submissions.dart';

class CourseTeacherPage extends StatefulWidget {
  const CourseTeacherPage({
    super.key,
    required this.model,
    required this.course,
    required this.classes,
  });

  final CommunityViewModel model;
  final Map<String, dynamic> course;
  final Iterable<String> classes;

  @override
  State<CourseTeacherPage> createState() => _CourseTeacherPageState();
}

class _CourseTeacherPageState extends State<CourseTeacherPage>
    with SingleTickerProviderStateMixin {
  late final tabs = TabController(length: 3, vsync: this);
  AppLifecycleListener? portalReturn;
  late Future<CourseGradebook> gradebook = loadGradebook();
  late Future<List<PendingSubmission>> submissions = loadPendingSubmissions(
    repository,
    courseId,
  );

  String get courseId => widget.course['_id'] as String;
  ApiCommunityRepository get repository =>
      widget.model.repository as ApiCommunityRepository;

  Future<CourseGradebook> loadGradebook() =>
      CourseGradebook.load(repository, courseId);

  void refreshGradebook() => setState(() => gradebook = loadGradebook());

  Future<void> openEvaluation(
    CourseGradebook data,
    CourseEvaluation evaluation,
  ) async {
    await data.openEvaluation(context, repository, courseId, evaluation);
    if (mounted) refreshSummary();
  }

  void refreshSummary() => setState(() {
    gradebook = loadGradebook();
    submissions = loadPendingSubmissions(repository, courseId);
  });

  Future<void> openPortal({String? activityId}) async {
    final api = Uri.parse(repository.client.dio.options.baseUrl);
    final url = api.replace(
      pathSegments: ['cursos', courseId],
      queryParameters: {
        'tab': activityId == null ? 'materiales' : 'calificaciones',
        'actividad': ?activityId,
      },
    );
    portalReturn ??= AppLifecycleListener(
      onResume: () {
        portalReturn?.dispose();
        portalReturn = null;
        refreshSummary();
      },
    );
    try {
      if (await launchUrl(url, mode: LaunchMode.externalApplication)) return;
    } catch (_) {
      // The platform can throw or report that no browser could handle the URL.
    }
    portalReturn?.dispose();
    portalReturn = null;
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(tr('No pudimos abrir el curso en la web.'))),
      );
    }
  }

  @override
  void dispose() {
    portalReturn?.dispose();
    tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final course = widget.course;
    final fonts = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(course['name'] as String, style: fonts.headlineMedium),
              const SizedBox(height: 4),
              Text(
                [
                  if (course['groupName'] case final String group
                      when group.isNotEmpty)
                    group,
                  tr('Profesor'),
                ].join(' · '),
                style: fonts.bodyMedium?.copyWith(color: AppTheme.muted),
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: TabBar(
            controller: tabs,
            indicator: const UnderlineTabIndicator(
              borderSide: BorderSide(color: AppTheme.forest, width: 3),
            ),
            indicatorSize: TabBarIndicatorSize.tab,
            dividerColor: Colors.transparent,
            isScrollable: MediaQuery.textScalerOf(context).scale(14) > 17,
            tabs: [
              Tab(text: tr('Resumen')),
              Tab(text: tr('Asistencia')),
              Tab(text: tr('Notas')),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<CourseGradebook>(
            future: gradebook,
            builder: (context, snapshot) => ListenableBuilder(
              listenable: tabs,
              builder: (context, _) => IndexedStack(
                index: tabs.index,
                sizing: StackFit.expand,
                children: [
                  _Summary(
                    course: course,
                    classes: widget.classes,
                    gradebook: snapshot,
                    submissions: submissions,
                    onAttendance: () => tabs.animateTo(1),
                    onMaterials: () => openPortal(),
                    onSubmission: (id) => openPortal(activityId: id),
                    onEvaluation: (evaluation) =>
                        openEvaluation(snapshot.data!, evaluation),
                    onStudents: snapshot.hasData
                        ? () => openCoursePage(
                            context,
                            tr('Alumnos'),
                            _CourseStudents(students: snapshot.data!.students),
                          )
                        : null,
                    onRetry: refreshGradebook,
                    onRetrySubmissions: () => setState(
                      () => submissions = loadPendingSubmissions(
                        repository,
                        courseId,
                      ),
                    ),
                  ),
                  ListView(
                    key: const PageStorageKey('teacher-attendance'),
                    padding: const EdgeInsets.all(20),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    children: [
                      CourseRoster(model: widget.model, course: course),
                    ],
                  ),
                  if (snapshot.hasData)
                    CourseTeacherGrades(
                      gradebook: snapshot.data!,
                      onOpen: (evaluation) =>
                          openEvaluation(snapshot.data!, evaluation),
                    )
                  else if (snapshot.hasError)
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: _CourseLoadError(
                        error: snapshot.error!,
                        onRetry: refreshGradebook,
                      ),
                    )
                  else
                    const Center(child: CircularProgressIndicator()),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({
    required this.course,
    required this.classes,
    required this.gradebook,
    required this.submissions,
    required this.onAttendance,
    required this.onMaterials,
    required this.onSubmission,
    required this.onEvaluation,
    required this.onStudents,
    required this.onRetry,
    required this.onRetrySubmissions,
  });

  final Map<String, dynamic> course;
  final Iterable<String> classes;
  final AsyncSnapshot<CourseGradebook> gradebook;
  final Future<List<PendingSubmission>> submissions;
  final VoidCallback onAttendance, onMaterials, onRetry, onRetrySubmissions;
  final ValueChanged<String> onSubmission;
  final ValueChanged<CourseEvaluation> onEvaluation;
  final VoidCallback? onStudents;

  String nextSession() {
    if (classes.isEmpty) return nextCourseClass(classes);
    final time = course['time'];
    final location = course['location'];
    final clock = time is String ? DateTime.tryParse('2000-01-01T$time') : null;
    return [
      nextCourseClass(classes),
      if (clock != null) DateFormat.jm(appLocale).format(clock),
      if (location is String && location.trim().isNotEmpty) location,
    ].join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final fonts = Theme.of(context).textTheme;
    final data = gradebook.data;
    final today = DateUtils.dateOnly(DateTime.now());
    final pendingGrades = data?.evaluations
        .where(
          (evaluation) =>
              (DateTime.tryParse(evaluation.date ?? '')?.isAfter(today) !=
                  true) &&
              data.missingFor(evaluation) > 0,
        )
        .firstOrNull;
    final missing = pendingGrades == null ? 0 : data!.missingFor(pendingGrades);
    final total = data?.students.length ?? course['studentsCount'] as int?;
    return ListView(
      key: const PageStorageKey('teacher-summary'),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppTheme.leaf,
            borderRadius: BorderRadius.circular(16),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(tr('Próxima clase'), style: fonts.titleLarge),
              const SizedBox(height: 6),
              Text(
                nextSession(),
                style: fonts.bodyMedium?.copyWith(color: AppTheme.muted),
              ),
              const SizedBox(height: 14),
              FilledButton.icon(
                onPressed: onAttendance,
                style: FilledButton.styleFrom(
                  minimumSize: const Size(0, 48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                icon: const AppIcon(
                  Symbol.calendar,
                  color: Colors.white,
                  size: 20,
                ),
                label: Text(tr('Registrar asistencia')),
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(tr('Por hacer'), style: fonts.titleLarge),
        const SizedBox(height: 8),
        FutureBuilder<List<PendingSubmission>>(
          future: submissions,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _CourseLoadError(
                error: snapshot.error!,
                onRetry: onRetrySubmissions,
              );
            }
            final pending = snapshot.data;
            if (pending == null) {
              return const LinearProgressIndicator(minHeight: 2);
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in pending)
                  _SummaryRow(
                    icon: Symbol.document,
                    title: item.count == 1
                        ? tr('Revisar 1 entrega')
                        : tr('Revisar {{p0}} entregas', {'p0': item.count}),
                    subtitle: item.title,
                    onTap: () => onSubmission(item.id),
                  ),
                if (pendingGrades == null && data != null && pending.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(tr('Todo al día.')),
                  ),
              ],
            );
          },
        ),
        if (gradebook.hasError)
          _CourseLoadError(error: gradebook.error!, onRetry: onRetry)
        else if (pendingGrades != null)
          _SummaryRow(
            icon: Symbol.edit,
            title: missing == 1
                ? tr('Completar 1 nota')
                : tr('Completar {{p0}} notas', {'p0': missing}),
            subtitle: pendingGrades.name,
            onTap: () => onEvaluation(pendingGrades),
          ),
        const SizedBox(height: 24),
        Text(tr('Aula'), style: fonts.titleLarge),
        const SizedBox(height: 8),
        _SummaryRow(
          icon: Symbol.book,
          title: tr('Materiales y tareas'),
          subtitle: tr('Guías, lecturas y entregas'),
          onTap: onMaterials,
        ),
        _SummaryRow(
          icon: Symbol.people,
          title: tr('Alumnos'),
          subtitle: total == null
              ? null
              : total == 1
              ? tr('1 inscrito')
              : tr('{{p0}} inscritos', {'p0': total}),
          onTap: onStudents,
          divider: false,
        ),
      ],
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.onTap,
    this.divider = true,
  });
  final Symbol icon;
  final String title;
  final String? subtitle;
  final VoidCallback? onTap;
  final bool divider;

  @override
  Widget build(BuildContext context) {
    final fonts = Theme.of(context).textTheme;
    return Column(
      children: [
        ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8),
          minVerticalPadding: 8,
          minLeadingWidth: 20,
          leading: AppIcon(icon, color: AppTheme.forest, size: 20),
          title: Text(title, style: fonts.titleMedium),
          subtitle: subtitle == null
              ? null
              : Text(
                  subtitle!,
                  style: fonts.bodyMedium?.copyWith(color: AppTheme.muted),
                ),
          trailing: onTap == null
              ? null
              : const AppIcon(Symbol.arrow, color: AppTheme.forest, size: 18),
          onTap: onTap,
        ),
        if (divider)
          Divider(height: 1, color: AppTheme.forest.withValues(alpha: 0.10)),
      ],
    );
  }
}

class _CourseStudents extends StatelessWidget {
  const _CourseStudents({required this.students});
  final List<RosterStudent> students;

  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(20),
    children: [
      if (students.isEmpty) Text(tr('Aún no hay alumnos inscritos.')),
      for (final student in students)
        ListTile(
          contentPadding: EdgeInsets.zero,
          leading: const AppIcon(Symbol.user, size: 20),
          title: Text(student.name),
        ),
    ],
  );
}

class _CourseLoadError extends StatelessWidget {
  const _CourseLoadError({required this.error, required this.onRetry});
  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => FeedbackPanel(
    friendlyError(error),
    error: true,
    action: TextButton(onPressed: onRetry, child: Text(tr('Reintentar'))),
  );
}

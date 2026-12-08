import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/course_progress.dart';
import '../../../../l10n/locale.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../view_models/community_view_model.dart';
import 'course_page.dart';

typedef RosterStudent = ({String id, String name});
typedef EvaluationData = ({
  List<CourseEvaluation> evaluations,
  List<RosterStudent> students,
  Map<(String, String), CourseGrade> grades,
});

class CourseTeacherGrades extends StatefulWidget {
  const CourseTeacherGrades({
    super.key,
    required this.model,
    required this.courseId,
    required this.courseName,
  });

  final CommunityViewModel model;
  final String courseId, courseName;

  @override
  State<CourseTeacherGrades> createState() => _CourseTeacherGradesState();
}

class _CourseTeacherGradesState extends State<CourseTeacherGrades> {
  late Future<EvaluationData> request = load();
  String get root => '/academy/courses/${widget.courseId}';
  ApiCommunityRepository get repository =>
      widget.model.repository as ApiCommunityRepository;

  Future<EvaluationData> load() async {
    final response = await Future.wait([
      for (final resource in ['evaluations', 'students', 'grades'])
        repository.client.dio.get<List<dynamic>>('$root/$resource'),
    ]);
    return (
      evaluations: [
        for (final row in courseRows(response[0].data))
          CourseEvaluation.fromJson(row),
      ],
      students: [
        for (final row in courseRows(response[1].data))
          if (row['result'] != 'REMOVED' && row['memberId'] is String)
            (
              id: row['memberId'] as String,
              name: row['memberName'] as String? ?? tr('Alumno'),
            ),
      ],
      grades: {
        for (final row in courseRows(response[2].data))
          (row['evaluationId'] as String, row['memberId'] as String):
              CourseGrade.fromJson(row),
      },
    );
  }

  Future<void> openEvaluation(
    CourseEvaluation evaluation,
    EvaluationData data,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CoursePage(
          title: tr('Notas del curso'),
          body: _EvaluationForm(
            evaluation: evaluation,
            students: data.students,
            grades: {
              for (final student in data.students)
                student.id: data.grades[(evaluation.id, student.id)],
            },
            save: (records) => repository.client.dio.post<void>(
              '$root/grades',
              data: {'records': records},
            ),
          ),
        ),
      ),
    );
    if (mounted) {
      setState(() {
        request = load();
      });
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder<EvaluationData>(
    future: request,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return Padding(
          padding: const EdgeInsets.all(24),
          child: FeedbackPanel(
            friendlyError(snapshot.error!),
            error: true,
            action: TextButton(
              onPressed: () => setState(() {
                request = load();
              }),
              child: Text(tr('Reintentar')),
            ),
          ),
        );
      }
      if (!snapshot.hasData) {
        return const Center(child: CircularProgressIndicator());
      }
      final data = snapshot.data!;
      return ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        children: [
          Text(
            widget.courseName,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 24),
          Text(
            tr('Evaluaciones'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          if (data.evaluations.isEmpty) Text(tr('Aún no hay evaluaciones.')),
          for (final evaluation in data.evaluations)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(evaluation.name),
              trailing: const AppIcon(Symbol.arrow, size: 18),
              onTap: () => openEvaluation(evaluation, data),
            ),
        ],
      );
    },
  );
}

class _EvaluationForm extends StatefulWidget {
  const _EvaluationForm({
    required this.evaluation,
    required this.students,
    required this.grades,
    required this.save,
  });
  final CourseEvaluation evaluation;
  final List<RosterStudent> students;
  final Map<String, CourseGrade?> grades;
  final Future<void> Function(List<Map<String, Object?>>) save;

  @override
  State<_EvaluationForm> createState() => _EvaluationFormState();
}

class _EvaluationFormState extends State<_EvaluationForm> {
  final form = GlobalKey<FormState>();
  final scores = <String, String>{};
  final comments = <String, String>{};
  bool saving = false;
  String? error;
  bool allowPop = false;
  bool get dirty => scores.isNotEmpty || comments.isNotEmpty;

  String initialScore(String id) => widget.grades[id]?.score.toString() ?? '';
  num? parse(String value) => num.tryParse(value.trim().replaceAll(',', '.'));

  String? validate(String id, String raw) {
    if (raw.trim().isEmpty) {
      return (comments[id] ?? '').trim().isNotEmpty
          ? tr('Escribe una nota para guardar el comentario.')
          : null;
    }
    final value = parse(raw);
    if (value == null ||
        !value.isFinite ||
        value < 0 ||
        value > widget.evaluation.maxScore) {
      return tr('Revisa el rango de la nota.');
    }
    return null;
  }

  Future<void> discard() async {
    if (saving ||
        !await confirmDiscard(
          context,
          message: tr('Se perderán los cambios de las notas.'),
        )) {
      return;
    }
    if (!mounted) return;
    setState(() => allowPop = true);
    await WidgetsBinding.instance.endOfFrame;
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> save() async {
    if (saving || !form.currentState!.validate()) return;
    final records = <Map<String, Object?>>[];
    for (final id in {...scores.keys, ...comments.keys}) {
      records.add({
        'evaluationId': widget.evaluation.id,
        'memberId': id,
        'score': parse(scores[id] ?? initialScore(id)),
        if (comments.containsKey(id)) 'comment': comments[id],
      });
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      saving = true;
      error = null;
    });
    try {
      await widget.save(records);
      if (!mounted) return;
      setState(() => allowPop = true);
      await WidgetsBinding.instance.endOfFrame;
      if (mounted) Navigator.of(context).pop();
    } catch (failure) {
      if (mounted) setState(() => error = friendlyError(failure));
    } finally {
      if (mounted) setState(() => saving = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: allowPop || (!dirty && !saving),
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop && dirty) discard();
    },
    child: Form(
      key: form,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 12, 24, 24),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        children: [
          Text(
            widget.evaluation.name,
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 8),
          Text(tr('Nota máxima: {{p0}}', {'p0': widget.evaluation.maxScore})),
          const SizedBox(height: 24),
          if (widget.students.isEmpty)
            Text(tr('Aún no hay alumnos inscritos.')),
          for (final student in widget.students) ...[
            Text(student.name, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            TextFormField(
              initialValue: initialScore(student.id),
              decoration: InputDecoration(labelText: tr('Nota')),
              readOnly: saving,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
              ],
              textInputAction: TextInputAction.done,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              validator: (raw) => validate(student.id, raw ?? ''),
              onChanged: (value) => setState(() {
                if (value == initialScore(student.id)) {
                  scores.remove(student.id);
                } else {
                  scores[student.id] = value;
                }
              }),
            ),
            const SizedBox(height: 12),
            TextFormField(
              initialValue: widget.grades[student.id]?.comment ?? '',
              decoration: InputDecoration(labelText: tr('Comentario opcional')),
              readOnly: saving,
              maxLength: 2000,
              textInputAction: TextInputAction.done,
              onTapOutside: (_) =>
                  FocusManager.instance.primaryFocus?.unfocus(),
              onChanged: (value) => setState(() {
                if (value == (widget.grades[student.id]?.comment ?? '')) {
                  comments.remove(student.id);
                } else {
                  comments[student.id] = value;
                }
              }),
            ),
            const SizedBox(height: 24),
          ],
          if (error != null) ...[
            FeedbackPanel(error!, error: true),
            const SizedBox(height: 12),
          ],
          if (widget.students.isNotEmpty)
            FilledButton(
              onPressed: saving || !dirty ? null : save,
              child: Text(tr(saving ? 'Guardando…' : 'Guardar notas')),
            ),
        ],
      ),
    ),
  );
}

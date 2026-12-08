import '../../../../l10n/locale.dart';
import 'attendance_person_card.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../view_models/community_view_model.dart';

class CourseRoster extends StatefulWidget {
  const CourseRoster({super.key, required this.model, required this.course});
  final CommunityViewModel model;
  final Map<String, dynamic> course;
  @override
  State<CourseRoster> createState() => _CourseRosterState();
}

class _CourseRosterState extends State<CourseRoster> {
  List<dynamic>? students;
  final marks = <String, bool>{};
  String? message;
  bool busy = false;
  String get date => DateFormat('yyyy-MM-dd').format(DateTime.now());
  ApiCommunityRepository get repo =>
      widget.model.repository as ApiCommunityRepository;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    try {
      final root = '/academy/courses/${widget.course['_id']}';
      final rows = (await repo.client.dio.get<List<dynamic>>(
        '$root/students',
      )).data!;
      final attendance = (await repo.client.dio.get<List<dynamic>>(
        '$root/attendance',
        queryParameters: {'from': date, 'to': date},
      )).data!;
      for (final r in attendance) {
        marks[r['memberId']] = r['present'] == true;
      }
      if (mounted) {
        setState(
          () => students = rows.where((s) => s['result'] != 'REMOVED').toList(),
        );
      }
    } catch (e) {
      if (mounted) setState(() => message = friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        widget.course['name'],
        style: Theme.of(context).textTheme.headlineMedium,
      ),
      Text(
        tr("Asistencia · {{p0}}", {
          'p0': DateFormat.MMMMEEEEd(appLocale).format(DateTime.now()),
        }),
      ),
      if (message != null) Text(message!),
      if (students == null) const LinearProgressIndicator(),
      const SizedBox(height: 16),
      for (final s in students ?? [])
        AttendancePersonCard(
          name: s['memberName'] ?? tr("Alumno"),
          present: marks[s['memberId']],
          onChanged: busy
              ? null
              : (present) => setState(() => marks[s['memberId']] = present),
        ),
      const SizedBox(height: 24),
      FilledButton(
        onPressed:
            busy ||
                students == null ||
                students!.isEmpty ||
                students!.any((s) => !marks.containsKey(s['memberId']))
            ? null
            : () async {
                setState(() => busy = true);
                try {
                  await repo.client.dio.post<void>(
                    '/academy/courses/${widget.course['_id']}/attendance',
                    data: {
                      'date': date,
                      'records': [
                        for (final s in students!)
                          {
                            'memberId': s['memberId'],
                            'present': marks[s['memberId']],
                          },
                      ],
                    },
                  );
                  if (mounted) {
                    setState(() => message = tr("Asistencia guardada."));
                  }
                } catch (e) {
                  if (mounted) setState(() => message = friendlyError(e));
                } finally {
                  if (mounted) setState(() => busy = false);
                }
              },
        child: Text(busy ? tr("Guardando…") : tr("Guardar asistencia")),
      ),
    ],
  );
}

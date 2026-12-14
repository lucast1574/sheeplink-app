import '../../../../data/repositories/community_repository.dart';
import 'devotional_progress/devotional_progress_page.dart';
import '../../../../l10n/locale.dart';
import 'daily_journal.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../view_models/community_view_model.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import 'birthday_section.dart';
import 'service_section.dart';

class TodayView extends StatelessWidget {
  const TodayView({
    super.key,
    required this.model,
    required this.onAttendance,
    this.serviceKey,
  });
  final Key? serviceKey;
  final CommunityViewModel model;
  final VoidCallback onAttendance;
  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        toBeginningOfSentenceCase(
          DateFormat.MMMMEEEEd(
            appLocale,
          ).format(DateTime.now().toUtc().subtract(const Duration(hours: 5))),
        ),
        style: const TextStyle(fontSize: 13),
      ),
      const SizedBox(height: 10),
      Text(
        tr("Hola, {{p0}}.", {'p0': model.session!.name.split(' ').first}),
        style: Theme.of(context).textTheme.headlineLarge,
      ),
      const SizedBox(height: 20),
      DailyJournal(
        model: model,
        onProgress: model.repository is ApiCommunityRepository
            ? () => openProgress(context, model)
            : null,
      ),
      const SizedBox(height: 24),
      ServiceSection(key: serviceKey, assignments: model.personal.assignments),
      const SizedBox(height: 24),
      if (model.canWrite)
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppTheme.leaf,
            borderRadius: BorderRadius.circular(24),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const AppIcon(Symbol.people, color: AppTheme.forest),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      model.cell?.name ?? tr('Tu célula'),
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                model.cell == null
                    ? tr("Todavía no tienes una célula asignada.")
                    : tr("{{p0}} integrantes para acompañar.", {
                        'p0': model.members.length,
                      }),
                style: const TextStyle(color: AppTheme.muted),
              ),
              const SizedBox(height: 24),
              if (model.cell != null)
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.forest,
                    foregroundColor: Colors.white,
                  ),
                  onPressed: onAttendance,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(child: Text(tr("Marcar asistencia"))),
                      SizedBox(width: 14),
                      AppIcon(Symbol.arrow),
                    ],
                  ),
                ),
            ],
          ),
        ),
      const SizedBox(height: 24),
      BirthdaySection(
        members: model.members,
        timezone: model.cell?.timezone ?? "America/Lima",
      ),
    ],
  );
}

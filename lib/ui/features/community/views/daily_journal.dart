import 'dart:async';

import '../../../core/widgets/share_text_button.dart';
import '../../../../l10n/locale.dart';
import 'package:flutter/material.dart';
import '../../../../domain/models/devotional_journal.dart';
import '../../../../data/repositories/community_repository.dart';
import '../../../../data/repositories/devotional_progress_api.dart';
import 'devotional_progress/streak_recovery_link.dart';
import 'devotional_streak_card.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/devotional_review.dart';
import '../view_models/community_view_model.dart';

class DailyJournal extends StatefulWidget {
  const DailyJournal({super.key, required this.model});
  final CommunityViewModel model;
  @override
  State<DailyJournal> createState() => _DailyJournalState();
}

class _DailyJournalState extends State<DailyJournal> {
  final reading = TextEditingController(), reflection = TextEditingController();
  late final draft = Listenable.merge([reading, reflection]);
  DevotionalJournal? journal;
  String? message;
  bool busy = false;
  late final AppLifecycleListener lifecycle;

  DateTime get today {
    // The journal API uses Peru's calendar day (UTC−05:00).
    final lima = DateTime.now().toUtc().subtract(const Duration(hours: 5));
    return DateTime.utc(lima.year, lima.month, lima.day);
  }

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () {
        final current = journal;
        if (!busy &&
            current != null &&
            current.day != today &&
            matchesSaved(current)) {
          load();
        }
      },
    );
    load();
  }

  bool matchesSaved(DevotionalJournal current) =>
      reading.text.trim() == current.reading &&
      reflection.text.trim() == current.reflection;

  String? shareText(String title) {
    final current = journal;
    if (busy ||
        current == null ||
        !current.completedToday ||
        !matchesSaved(current)) {
      return null;
    }
    return [
      title,
      displayDate(current.day, weekday: true),
      '',
      tr('Lectura bíblica'),
      current.reading,
      '',
      tr('Mi reflexión'),
      current.reflection,
    ].join('\n');
  }

  Future<void> load() async {
    setState(() => busy = true);
    try {
      final result = await widget.model.repository.devotionalJournal(today);
      if (!mounted) return;
      reading.text = result.reading;
      reflection.text = result.reflection;
      setState(() {
        journal = result;
        message = null;
      });
    } catch (error) {
      if (mounted) setState(() => message = friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> save() async {
    final current = journal;
    if (busy || current == null) return;
    final savedReading = reading.text.trim();
    final savedReflection = reflection.text.trim();
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      await widget.model.repository.saveDevotional(
        current,
        savedReading,
        savedReflection,
      );
      if (!mounted) return;
      setState(() {
        journal = current.withSavedEntry(savedReading, savedReflection);
        message = tr('Devocional guardado.');
      });
      if (!current.completedToday) unawaited(_reviewSavedDevotional());
    } catch (error) {
      if (mounted) setState(() => message = friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reviewSavedDevotional() async {
    await WidgetsBinding.instance.endOfFrame;
    await requestDevotionalReview(
      canPrompt: () => mounted && ModalRoute.isCurrentOf(context) == true,
    );
  }

  @override
  void dispose() {
    lifecycle.dispose();
    reading.dispose();
    reflection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Card(
    elevation: 0,
    color: Theme.of(context).colorScheme.surface,
    margin: EdgeInsets.zero,
    child: Padding(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            tr("Mi devocional de hoy"),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          Text(tr("Lectura bíblica")),
          const SizedBox(height: 8),
          TextField(
            controller: reading,
            readOnly: busy || journal == null,
            decoration: const InputDecoration(hintText: 'Ej. Salmo 23'),
            textInputAction: TextInputAction.next,
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
          ),
          const SizedBox(height: 16),
          Text(tr("Mi reflexión")),
          const SizedBox(height: 8),
          TextField(
            controller: reflection,
            readOnly: busy || journal == null,
            minLines: 4,
            maxLines: 10,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => FocusScope.of(context).unfocus(),
            onTapOutside: (_) => FocusScope.of(context).unfocus(),
            decoration: InputDecoration(
              hintText: tr("¿Qué te dejó la lectura de hoy?"),
            ),
          ),
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(message!),
            ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: FilledButton(
                  onPressed: busy || journal == null ? null : save,
                  child: Text(
                    busy && journal != null ? tr('Guardando…') : tr('Guardar'),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: ListenableBuilder(
                    listenable: draft,
                    builder: (context, _) {
                      final title = tr('Mi devocional');
                      return ShareTextButton(
                        label: tr('Compartir'),
                        title: title,
                        text: shareText(title),
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
          if (journal case final current?) ...[
            const SizedBox(height: 24),
            DevotionalStreakCard(journal: current),
            if (streakWebCheckout)
              if (widget.model.repository case ApiCommunityRepository repo)
                StreakRecoveryLink(
                  api: DevotionalProgressApi(repo.client),
                  onReturn: () {
                    if (!busy && matchesSaved(current)) load();
                  },
                ),
          ],
        ],
      ),
    ),
  );
}

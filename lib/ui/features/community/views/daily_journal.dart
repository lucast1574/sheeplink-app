import '../../../core/widgets/share_text_button.dart';
import '../../../../l10n/locale.dart';
import 'package:flutter/material.dart';
import '../../../../domain/models/devotional_journal.dart';
import 'devotional_streak_card.dart';
import '../../../../data/services/api_client.dart';
import '../view_models/community_view_model.dart';

class DailyJournal extends StatefulWidget {
  const DailyJournal({super.key, required this.model});
  final CommunityViewModel model;
  @override
  State<DailyJournal> createState() => _DailyJournalState();
}

class _DailyJournalState extends State<DailyJournal> {
  final reading = TextEditingController(), reflection = TextEditingController();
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
            reading.text == current.reading &&
            reflection.text == current.reflection) {
          load();
        }
      },
    );
    load();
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
    final current = journal!;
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
    } catch (error) {
      if (mounted) setState(() => message = friendlyError(error));
    } finally {
      if (mounted) setState(() => busy = false);
    }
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
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 8,
            runSpacing: 8,
            children: [
              if (journal case final current? when current.completedToday)
                ShareTextButton(
                  label: tr('Compartir devocional'),
                  title: tr('Mi devocional'),
                  text: [
                    tr('Mi devocional'),
                    displayDate(current.day, weekday: true),
                    '',
                    tr('Lectura bíblica'),
                    current.reading,
                    '',
                    tr('Mi reflexión'),
                    current.reflection,
                  ].join('\n'),
                ),
              TextButton(
                onPressed: busy || journal == null ? null : save,
                child: Text(
                  busy && journal != null
                      ? tr('Guardando…')
                      : tr('Guardar devocional'),
                ),
              ),
            ],
          ),
          if (journal case final current?) ...[
            const SizedBox(height: 24),
            DevotionalStreakCard(journal: current),
          ],
        ],
      ),
    ),
  );
}

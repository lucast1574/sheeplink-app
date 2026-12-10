import 'dart:async';

import '../../../core/widgets/share_text_button.dart';
import '../../../core/widgets/app_icon.dart';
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
  const DailyJournal({super.key, required this.model, this.now = DateTime.now});
  final CommunityViewModel model;
  final DateTime Function() now;
  @override
  State<DailyJournal> createState() => _DailyJournalState();
}

class _DailyJournalState extends State<DailyJournal> {
  final reading = TextEditingController(), reflection = TextEditingController();
  DevotionalJournal? journal;
  String? message;
  bool busy = false;
  bool editing = false;
  Timer? _nextDay;
  late final AppLifecycleListener lifecycle;

  static const _limaOffset = Duration(hours: 5);

  DateTime _limaDay(DateTime instant) {
    final local = instant.toUtc().subtract(_limaOffset);
    return DateTime.utc(local.year, local.month, local.day);
  }

  DateTime get today => _limaDay(widget.now());

  @override
  void initState() {
    super.initState();
    lifecycle = AppLifecycleListener(
      onResume: () => _refreshDay(refreshSaved: true),
    );
    _refreshDay();
  }

  void _refreshDay({bool refreshSaved = false}) {
    _nextDay?.cancel();
    final instant = widget.now().toUtc();
    final day = _limaDay(instant);
    final nextMidnight = day.add(const Duration(days: 1)).add(_limaOffset);
    _nextDay = Timer(nextMidnight.difference(instant), _refreshDay);

    if (busy) return;
    final current = journal;
    if (current == null ||
        (matchesSaved(current) &&
            (current.day != day || (refreshSaved && !editing)))) {
      unawaited(load());
    } else if (current.day != day) {
      setState(() {});
    }
  }

  bool matchesSaved(DevotionalJournal current) =>
      reading.text.trim() == current.reading &&
      reflection.text.trim() == current.reflection;

  String? shareText(String title) {
    final current = journal;
    if (busy || editing || current == null || !current.hasEntry) return null;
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
    final day = today;
    setState(() => busy = true);
    try {
      final result = await widget.model.repository.devotionalJournal(day);
      if (!mounted) return;
      reading.text = result.reading;
      reflection.text = result.reflection;
      setState(() {
        journal = result;
        message = null;
        editing = false;
      });
    } catch (error) {
      if (mounted) setState(() => message = friendlyError(error));
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (day != today) _refreshDay();
      }
    }
  }

  void _cancelEdit(DevotionalJournal entry) {
    FocusScope.of(context).unfocus();
    reading.text = entry.reading;
    reflection.text = entry.reflection;
    setState(() {
      editing = false;
      message = null;
    });
    _refreshDay();
  }

  Future<void> save() async {
    final current = journal;
    if (busy || current == null || (current.hasEntry && !editing)) return;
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
        message = null;
        editing = false;
      });
      if (!current.hasEntry && current.day == today) {
        unawaited(_reviewSavedDevotional());
      }
    } catch (error) {
      if (mounted) setState(() => message = friendlyError(error));
    } finally {
      if (mounted) {
        setState(() => busy = false);
        if (current.day != today) _refreshDay();
      }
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
    _nextDay?.cancel();
    reading.dispose();
    reflection.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = journal;
    final saved = current?.hasEntry == true;
    final isPastDay = current != null && current.day != today;
    final readOnly = busy || current == null || (saved && !editing);
    final feedback =
        message ?? (saved && !editing ? tr('Devocional guardado.') : null);
    final shareTitle = tr('Mi devocional');
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.zero,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              isPastDay
                  ? '$shareTitle · ${displayDate(current.day, weekday: true)}'
                  : tr('Mi devocional de hoy'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 16),
            Text(tr("Lectura bíblica")),
            const SizedBox(height: 8),
            TextField(
              controller: reading,
              readOnly: readOnly,
              canRequestFocus: !readOnly,
              decoration: const InputDecoration(hintText: 'Ej. Salmo 23'),
              textInputAction: TextInputAction.next,
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
            ),
            const SizedBox(height: 16),
            Text(tr("Mi reflexión")),
            const SizedBox(height: 8),
            TextField(
              controller: reflection,
              readOnly: readOnly,
              canRequestFocus: !readOnly,
              minLines: 4,
              maxLines: 10,
              textInputAction: TextInputAction.done,
              onSubmitted: (_) => FocusScope.of(context).unfocus(),
              onTapOutside: (_) => FocusScope.of(context).unfocus(),
              decoration: InputDecoration(
                hintText: tr("¿Qué te dejó la lectura de hoy?"),
              ),
            ),
            if (feedback != null)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: Text(feedback),
              ),
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: saved && !editing
                      ? OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () => setState(() {
                                  editing = true;
                                  message = null;
                                }),
                          icon: const AppIcon(Symbol.edit, size: 18),
                          label: Text(tr('Editar')),
                        )
                      : FilledButton(
                          onPressed: readOnly ? null : save,
                          child: Text(
                            tr(
                              busy && current != null
                                  ? 'Guardando…'
                                  : saved
                                  ? 'Guardar cambios'
                                  : 'Guardar',
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: current != null && (editing || isPastDay)
                        ? TextButton(
                            onPressed: busy ? null : () => _cancelEdit(current),
                            child: Text(tr('Cancelar')),
                          )
                        : ShareTextButton(
                            label: tr('Compartir'),
                            title: shareTitle,
                            text: shareText(shareTitle),
                          ),
                  ),
                ),
              ],
            ),
            if (current != null) ...[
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
}

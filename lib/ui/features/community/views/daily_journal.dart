import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/streak_store.dart';
import '../../../../data/services/api_client.dart';
import '../../../../data/services/devotional_review.dart';
import '../../../../domain/models/devotional_journal.dart';
import '../../../../l10n/locale.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/share_text_button.dart';
import '../view_models/community_view_model.dart';
import 'devotional_edit_sheet.dart';
import 'devotional_fields.dart';
import 'streak_recovery.dart';
import 'devotional_streak_card.dart';
import 'devotional_progress/streak_share_sheet.dart';
import 'journal_history.dart';

class DailyJournal extends StatefulWidget {
  const DailyJournal({
    super.key,
    required this.model,
    this.now = DateTime.now,
    this.store,
    this.onProgress,
  });
  final CommunityViewModel model;
  final StreakStore? store;
  final VoidCallback? onProgress;
  final DateTime Function() now;
  @override
  State<DailyJournal> createState() => _DailyJournalState();
}

class _DailyJournalState extends State<DailyJournal> {
  final reading = TextEditingController(), reflection = TextEditingController();
  DevotionalJournal? journal;
  String? message;
  bool busy = false;
  bool _editorOpen = false;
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

    if (busy || _editorOpen) return;
    final current = journal;
    if (current == null ||
        (matchesSaved(current) && (current.day != day || refreshSaved))) {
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
    if (busy || current == null || !current.hasEntry) return null;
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

  Future<void> _refreshStreak() async {
    final previous = journal;
    if (previous == null) return;
    final updated = await widget.model.repository.devotionalJournal(
      previous.day,
    );
    if (mounted && journal == previous) setState(() => journal = updated);
  }

  void _discardDraft(DevotionalJournal entry) {
    FocusScope.of(context).unfocus();
    reading.text = entry.reading;
    reflection.text = entry.reflection;
    setState(() {
      message = null;
    });
    _refreshDay();
  }

  Future<void> _persist(
    DevotionalJournal current,
    String savedReading,
    String savedReflection,
  ) async {
    await widget.model.repository.saveDevotional(
      current,
      savedReading,
      savedReflection,
    );
    if (!mounted) return;
    reading.text = savedReading;
    reflection.text = savedReflection;
    setState(() {
      journal = current.withSavedEntry(savedReading, savedReflection);
      message = null;
    });
  }

  Future<void> _edit(DevotionalJournal entry) async {
    if (busy || _editorOpen) return;
    _editorOpen = true;
    try {
      await editDevotionalSheet(
        context,
        entry,
        (reading, reflection) => _persist(entry, reading, reflection),
      );
    } finally {
      _editorOpen = false;
      if (mounted) _refreshDay();
    }
  }

  Future<void> save() async {
    final current = journal;
    if (busy || current == null || current.hasEntry) return;
    FocusScope.of(context).unfocus();
    setState(() => busy = true);
    try {
      await _persist(current, reading.text.trim(), reflection.text.trim());
      if (mounted && current.day == today) unawaited(_reviewSavedDevotional());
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
    final canSave = !busy && current != null && !saved;
    final shareTitle = tr('Mi devocional');
    final repo = widget.model.repository;
    Widget form(VoidCallback? onSave, {bool showStreak = true}) => Column(
      key: const ValueKey('daily-form'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (showStreak && current != null && !isPastDay) ...[
          DevotionalStreakCard.fromJournal(current, onOpen: widget.onProgress),
          const SizedBox(height: 20),
        ],
        Row(
          children: [
            Expanded(
              child: Text(
                isPastDay
                    ? '$shareTitle · ${displayDate(current.day, weekday: true)}'
                    : tr('Mi devocional de hoy'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (repo is ApiCommunityRepository && current != null)
              IconButton(
                tooltip: tr('Mi historial'),
                onPressed: () async {
                  FocusScope.of(context).unfocus();
                  await Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          JournalHistory(repository: repo, entry: current),
                    ),
                  );
                  if (mounted && matchesSaved(current)) await load();
                },
                icon: const AppIcon(Symbol.history),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (saved)
          _RegisteredDevotional(showTomorrow: !isPastDay)
        else
          DevotionalFields(
            reading: reading,
            reflection: reflection,
            enabled: canSave,
          ),
        if (message case final status?)
          Padding(padding: const EdgeInsets.only(top: 12), child: Text(status)),
        const SizedBox(height: 12),
        if (!saved && !isPastDay)
          FilledButton(
            onPressed: canSave ? onSave : null,
            child: Text(tr(busy ? 'Guardando…' : 'Guardar devocional')),
          )
        else
          Row(
            children: [
              Expanded(
                child: saved
                    ? OutlinedButton.icon(
                        onPressed: busy ? null : () => _edit(current!),
                        icon: const AppIcon(Symbol.edit, size: 18),
                        label: Text(tr('Editar')),
                      )
                    : FilledButton(
                        onPressed: canSave ? onSave : null,
                        child: Text(
                          tr(
                            busy && current != null ? 'Guardando…' : 'Guardar',
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: current != null && isPastDay && !saved
                      ? TextButton(
                          onPressed: busy ? null : () => _discardDraft(current),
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
      ],
    );

    final store =
        widget.store ??
        (supportsStreakPurchases && repo is ApiCommunityRepository
            ? StreakStore(repo.client)
            : null);
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surface,
      margin: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (current != null && store != null && !isPastDay)
            StreakRecovery(
              key: ValueKey(today),
              store: store,
              repository: repo,
              refresh: _refreshStreak,
              completedToday: current.completedToday,
              saving: busy,
              form: form,
              save: save,
            )
          else
            form(save),
          if (saved && current != null && current.streak > 0 && !isPastDay) ...[
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: () => showStreakShareSheet(context, current.streak),
              icon: const AppIcon(Symbol.share, size: 18),
              label: Text(tr('Compartir racha')),
            ),
          ],
        ],
      ),
    );
  }
}

class _RegisteredDevotional extends StatelessWidget {
  const _RegisteredDevotional({required this.showTomorrow});

  final bool showTomorrow;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.leaf,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIcon(Symbol.check, color: AppTheme.forest),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  tr('Devocional registrado'),
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (showTomorrow) ...[
                  const SizedBox(height: 4),
                  Text(tr('Mañana podrás registrar otro.')),
                ],
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

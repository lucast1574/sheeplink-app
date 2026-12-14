import 'course_page.dart';
import 'package:flutter/material.dart';
import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../../../../domain/models/devotional_journal.dart';
import '../../../../l10n/locale.dart';
import '../../../core/widgets/app_icon.dart';
import 'devotional_edit_sheet.dart';

class JournalHistory extends StatefulWidget {
  const JournalHistory({
    super.key,
    required this.repository,
    required this.entry,
  });
  final ApiCommunityRepository repository;
  final DevotionalJournal entry;
  @override
  State<JournalHistory> createState() => _JournalHistoryState();
}

class _JournalHistoryState extends State<JournalHistory> {
  final rows = <String, String>{};
  String? before, error;
  bool loading = false;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final page = await widget.repository.journalPage(
        widget.entry.memberId,
        devotionalDateKey(widget.entry.day),
        before,
      );
      for (final row
          in (page['history'] as List).cast<Map<String, dynamic>>()) {
        rows[row['date'] as String] = row['reading'] as String? ?? '';
      }
      before = page['nextBefore'] as String?;
    } catch (e) {
      error = friendlyError(e);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> edit(String key) async {
    setState(() => loading = true);
    try {
      final entry = await widget.repository.devotionalJournal(
        DateTime.parse('${key}T00:00:00Z'),
      );
      if (!mounted || !entry.hasEntry) return;
      await editDevotionalSheet(context, entry, (reading, reflection) async {
        await widget.repository.saveDevotional(entry, reading, reflection);
        rows[key] = reading;
      });
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(friendlyError(e))));
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => CoursePage(
    title: tr('Mi historial'),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        for (final row in rows.entries)
          ListTile(
            leading: const AppIcon(Symbol.book),
            title: Text(row.value),
            subtitle: Text(displayDate(DateTime.parse(row.key), weekday: true)),
            trailing: const AppIcon(Symbol.chevron),
            onTap: loading ? null : () => edit(row.key),
          ),
        if (loading) const LinearProgressIndicator(),
        if (error != null) Text(error!),
        if (!loading && rows.isEmpty && error == null)
          Text(tr('Aún no tienes devocionales.')),
        if (!loading && (before != null || error != null))
          TextButton(
            onPressed: load,
            child: Text(tr(error == null ? 'Ver más' : 'Reintentar')),
          ),
      ],
    ),
  );
}

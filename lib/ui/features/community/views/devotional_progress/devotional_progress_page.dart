import 'package:flutter/material.dart';

import '../../../../../data/repositories/devotional_progress_api.dart';
import '../../../../../data/services/api_client.dart';
import '../../../../../l10n/locale.dart';
import '../../../../core/widgets/feedback_panel.dart';
import '../course_page.dart';
import 'mission_reflection_sheet.dart';
import 'streak_ranking_view.dart';
import 'streak_recovery_link.dart';
import 'streak_stats_view.dart';

class DevotionalProgressPage extends StatefulWidget {
  const DevotionalProgressPage({super.key, required this.api});
  final DevotionalProgressApi api;

  @override
  State<DevotionalProgressPage> createState() => _DevotionalProgressPageState();
}

class _DevotionalProgressPageState extends State<DevotionalProgressPage> {
  late Future<DevotionalProgress> progress = widget.api.progress();
  late Future<DevotionalRanking> ranking = widget.api.ranking();
  bool working = false;
  String? error;

  Future<void> mission(String key, bool done) async {
    if (working) return;
    setState(() {
      working = true;
      error = null;
    });
    Future<void> save(String? reflection) async {
      final next = await widget.api.setMission(
        key,
        done,
        reflection: reflection,
      );
      if (mounted) {
        setState(() {
          progress = Future.value(next);
        });
      }
    }

    try {
      if (done) {
        await askMissionReflection(context, key, save);
      } else {
        await save(null);
      }
    } catch (cause) {
      if (mounted) setState(() => error = friendlyError(cause));
    } finally {
      if (mounted) setState(() => working = false);
    }
  }

  Widget panel<T extends Object>(
    Future<T> future,
    Widget Function(T) content,
    VoidCallback retry,
  ) => FutureBuilder<T>(
    future: future,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return snapshot.hasError
            ? ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  FeedbackPanel(friendlyError(snapshot.error!), error: true),
                  TextButton(onPressed: retry, child: Text(tr('Reintentar'))),
                ],
              )
            : const Center(child: CircularProgressIndicator());
      }
      return ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [content(snapshot.data!)],
      );
    },
  );

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 2,
    child: CoursePage(
      title: tr('Mi progreso devocional'),
      body: Column(
        children: [
          Builder(
            builder: (context) => CourseTabs(
              controller: DefaultTabController.of(context),
              labels: const ['Progreso', 'Top 10'],
            ),
          ),
          Expanded(
            child: TabBarView(
              children: [
                panel(
                  progress,
                  (value) => Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (error case final message?) ...[
                        FeedbackPanel(message, error: true),
                        const SizedBox(height: 12),
                      ],
                      StreakStatsView(
                        progress: value,
                        onMission: working ? null : mission,
                        recovery: streakWebCheckout
                            ? StreakRecoveryLink(
                                api: widget.api,
                                onReturn: () => setState(() {
                                  progress = widget.api.progress();
                                  ranking = widget.api.ranking();
                                }),
                              )
                            : null,
                      ),
                    ],
                  ),
                  () => setState(() {
                    progress = widget.api.progress();
                  }),
                ),
                panel(
                  ranking,
                  (value) => StreakRankingView(ranking: value),
                  () => setState(() {
                    ranking = widget.api.ranking();
                  }),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

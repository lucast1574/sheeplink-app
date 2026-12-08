import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../l10n/locale.dart';
export 'cell_workspace.dart';
import 'cell_meeting_selector.dart';
import 'cell_pane.dart';
import 'planner_activity_editor.dart';
import 'planner_activity_tile.dart';
import 'planner_share_page.dart';
import 'planner_activity_picker.dart';
import 'planner_activity_order.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/theme/app_theme.dart';
import '../../../../data/repositories/community_repository.dart';
import '../../../../data/services/api_client.dart';
import '../view_models/community_view_model.dart';

class CellPlanner extends StatefulWidget {
  const CellPlanner({super.key, required this.model, this.onPrepare});
  final VoidCallback? onPrepare;
  final CommunityViewModel model;
  @override
  State<CellPlanner> createState() => _CellPlannerState();
}

class _CellPlannerState extends State<CellPlanner> {
  final title = TextEditingController();
  List<Map<String, dynamic>> items = [];
  Map<String, String> participants = {};
  Map<String, dynamic>? plan;
  Map<String, dynamic> settings = {};
  String savedDraft = '';
  final pendingHabits = <String>{};
  String get draft => jsonEncode({'title': title.text, 'items': items});
  void changed() {
    widget.model.setPlannerDirty(
      draft != savedDraft || pendingHabits.isNotEmpty,
    );
  }

  List<Map<String, dynamic>> get habits => [
    for (final activity in settings['activities'] as List? ?? [])
      Map<String, dynamic>.from(activity),
  ];

  List<Map<String, dynamic>> get activeItems =>
      items.where((item) => item['enabled'] != false).toList();

  List<Map<String, dynamic>> get activityOptions {
    final byKey = <String, Map<String, dynamic>>{
      for (final item in items) item['key'] as String: item,
    };
    for (final raw in [...habits, ...?settings['options']]) {
      final item = Map<String, dynamic>.from(raw);
      byKey.putIfAbsent(item['key'] as String, () => item);
    }
    return orderPlannerActivities(byKey.values.toList());
  }

  Future<void> saveHabits(List<Map<String, dynamic>> activities) async {
    final response = await repo.client.dio.put<Map<String, dynamic>>(
      '/care/cells/${widget.model.cell!.id}/planner-settings',
      data: {'activities': activities, 'version': settings['version'] ?? 0},
    );
    if (mounted) setState(() => settings = response.data!);
  }

  Future<void> chooseActivities(bool habitual) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final options = activityOptions;
    final chosen = {
      for (final item in habitual ? habits : activeItems) item['key'] as String,
    };
    final configure = await showPlannerActivityPicker(
      context,
      title: habitual
          ? tr("Actividades habituales")
          : tr("Actividades de esta reunión"),
      description: habitual
          ? tr(
              "Se usarán en las nuevas reuniones. Las reuniones guardadas no cambian.",
            )
          : tr(
              "Elige lo que harán en esta fecha. Conservaremos las asignaciones de lo que no hagan.",
            ),
      options: options,
      selected: chosen,
      canConfigure: !habitual,
      onSave: (selected) async {
        if (habitual) {
          final existing = {for (final item in habits) item['key']: item};
          await saveHabits([
            for (final item in options)
              if (selected.contains(item['key'])) existing[item['key']] ?? item,
          ]);
        } else if (mounted) {
          final retained = {for (final item in items) item['key'], ...selected};
          setState(
            () => items = [
              for (final option in options)
                if (retained.contains(option['key']))
                  {...option, 'enabled': selected.contains(option['key'])},
            ],
          );
          changed();
        }
      },
    );
    if (configure == true && mounted) await chooseActivities(true);
  }

  String? error;
  bool busy = false;
  bool loading = true;
  ApiCommunityRepository get repo =>
      widget.model.repository as ApiCommunityRepository;
  @override
  void initState() {
    super.initState();
    load();
  }

  Future<bool> load() async {
    if (widget.model.cell == null) {
      setState(() => loading = false);
      return false;
    }
    try {
      final data = (await repo.client.dio.get<Map<String, dynamic>>(
        '/care/cells/${widget.model.cell!.id}',
        queryParameters: {'date': widget.model.day},
      )).data!;
      plan = data['plan'];
      settings = Map<String, dynamic>.from(data['plannerSettings'] ?? {});
      participants = {
        for (final member in [...?data['members'], ...?data['plannerMembers']])
          member['_id'] as String: member['name'] as String,
      };
      items = [
        for (final i in plan?['items'] ?? settings['activities'] ?? [])
          Map<String, dynamic>.from(i),
      ];
      if (plan == null &&
          !settings.containsKey('activities') &&
          items.isEmpty) {
        items = [
          for (final name in [
            tr("Bienvenida"),
            tr("Alabanza"),
            tr("Palabra"),
            tr("Oración"),
            tr("Despedida"),
          ])
            {'key': name, 'title': name, 'minutes': 10, 'notes': ''},
        ];
      }
      if (mounted) {
        items = orderPlannerActivities(items);
        title.text = plan?['title'] ?? '';
        savedDraft = draft;
        changed();
        error = null;
        setState(() {});
      }
      return true;
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
      return false;
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> editActivity(
    Map<String, String> people, {
    required bool editable,
    Map<String, dynamic>? item,
  }) async {
    FocusManager.instance.primaryFocus?.unfocus();
    final planned = await Navigator.of(context).push<PlannerActivityFields>(
      MaterialPageRoute(
        builder: (_) => PlannerActivityEditor(
          people: people,
          editable: editable,
          date: widget.model.date,
          initial: item == null
              ? null
              : (
                  title: item['title'] as String,
                  minutes: item['minutes'] as int,
                  memberId: item['memberId'] as String?,
                  notes: item['notes'] as String? ?? '',
                  habitual: pendingHabits.contains(item['key']),
                ),
        ),
      ),
    );
    if (!mounted || planned == null || !editable) return;
    final key = item?['key'] as String? ?? 'custom-${const Uuid().v4()}';
    final activity = {
      'key': key,
      'title': planned.title,
      'minutes': planned.minutes,
      'memberId': planned.memberId,
      'notes': planned.notes,
      'enabled': item?['enabled'] != false,
    };
    setState(() {
      if (item == null) {
        items = orderPlannerActivities([...items, activity]);
        if (planned.habitual) pendingHabits.add(key);
      } else {
        items = [
          for (final previous in items)
            if (previous['key'] == key) activity else previous,
        ];
      }
    });
    changed();
  }

  void sharePlan(Map<String, String> people, String cellName) {
    FocusManager.instance.primaryFocus?.unfocus();
    final preview = PlannerSharePage(
      title: title.text.trim(),
      subtitle: '$cellName · ${displayDate(widget.model.date, weekday: true)}',
      activities: [
        for (final item in activeItems)
          (
            title: item['title'] as String,
            minutes: item['minutes'] as int,
            person: people[item['memberId']],
          ),
      ],
    );
    Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => preview));
  }

  Future<void> savePlan() async {
    FocusManager.instance.primaryFocus?.unfocus();
    if (title.text.trim().isEmpty) {
      setState(() => error = tr('Escribe un título para el encuentro.'));
      return;
    }
    setState(() {
      busy = true;
      error = null;
    });
    widget.model.setPlannerBusy(true);
    final newHabits = [
      for (final item in items)
        if (pendingHabits.contains(item['key'])) item,
    ];
    try {
      if (plan == null || draft != savedDraft) {
        await repo.client.dio.put<void>(
          '/care/cells/${plan?['cellId'] ?? widget.model.cell!.id}/plan',
          data: {
            'date': widget.model.day,
            'title': title.text.trim(),
            'items': items,
            'participantCellIds': plan?['participantCellIds'] ?? [],
            'version': plan?['version'] ?? 0,
          },
        );
        final loaded = await load();
        if (!mounted || !loaded) return;
      }
      if (newHabits.isNotEmpty) {
        final existing = {for (final item in habits) item['key']};
        try {
          await saveHabits([
            ...habits,
            for (final item in newHabits)
              if (!existing.contains(item['key'])) {...item, 'enabled': true},
          ]);
        } catch (e) {
          if (mounted) {
            await load();
            if (mounted) {
              setState(
                () => error = tr(
                  'El plan se guardó. Vuelve a guardar para reintentar las actividades habituales.',
                ),
              );
            }
          }
          return;
        }
        if (!mounted) return;
        pendingHabits.clear();
        changed();
      }
      if (mounted) setState(() => error = tr('Plan guardado.'));
    } catch (e) {
      if (mounted) setState(() => error = friendlyError(e));
    } finally {
      widget.model.setPlannerBusy(false);
      if (mounted) setState(() => busy = false);
    }
  }

  @override
  void dispose() {
    title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final editable =
        widget.model.session?.permissions.contains('planner.write') ?? false;
    if (widget.model.cell == null) {
      return Text(tr("Selecciona una célula para consultar su plan semanal."));
    }
    if (loading) return const Center(child: CircularProgressIndicator());
    if (savedDraft.isEmpty && error != null) {
      return Column(
        children: [
          Text(error!),
          const SizedBox(height: 16),
          TextButton(onPressed: load, child: Text(tr("Reintentar plan"))),
        ],
      );
    }
    final people = {
      ...participants,
      for (final member in widget.model.members) member.id: member.name,
    };
    final scheduled = activeItems;
    return CellPane(
      storageKey: 'planner',
      model: widget.model,
      footer: editable
          ? FilledButton(
              onPressed: busy ? null : savePlan,
              child: Text(tr("Guardar plan")),
            )
          : null,
      children: [
        CellMeetingSelector(model: widget.model, onPrepare: widget.onPrepare),
        const SizedBox(height: 24),
        if (!editable) ...[
          Text(
            tr(
              'Puedes consultar el plan. Solo los responsables de la célula pueden editarlo.',
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Semantics(
                label: tr('Título del encuentro'),
                child: TextField(
                  key: const ValueKey('meeting-title'),
                  controller: title,
                  readOnly: !editable || busy,
                  style: Theme.of(context).textTheme.titleLarge,
                  onChanged: (_) => changed(),
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => FocusScope.of(context).unfocus(),
                  onTapOutside: (_) => FocusScope.of(context).unfocus(),
                  maxLength: 150,
                  maxLines: 2,
                  minLines: 1,
                  decoration: InputDecoration(
                    filled: false,
                    border: InputBorder.none,
                    enabledBorder: InputBorder.none,
                    focusedBorder: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 10),
                    hintText: tr('Título del encuentro'),
                    counterText: '',
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            ValueListenableBuilder(
              valueListenable: title,
              builder: (_, value, _) => FilledButton.tonalIcon(
                style: FilledButton.styleFrom(
                  backgroundColor: AppTheme.leaf,
                  foregroundColor: AppTheme.forest,
                ),
                icon: const AppIcon(Symbol.share, size: 18),
                label: Text(tr('Compartir')),
                onPressed:
                    busy || value.text.trim().isEmpty || scheduled.isEmpty
                    ? null
                    : () => sharePlan(people, widget.model.cell!.name),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: Text(
                tr('Actividades'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            if (scheduled.isNotEmpty)
              Text(
                tr('{{p0}} min en total', {
                  'p0': scheduled.fold<int>(
                    0,
                    (total, item) => total + (item['minutes'] as int),
                  ),
                }),
                style: const TextStyle(color: AppTheme.muted),
              ),
          ],
        ),
        const SizedBox(height: 8),
        if (scheduled.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Text(
              tr('No hay actividades seleccionadas para esta reunión.'),
            ),
          ),
        for (final item in scheduled)
          PlannerActivityTile(
            key: ValueKey('activity-${item['key']}'),
            title: item['title'] as String,
            minutes: item['minutes'] as int,
            subtitle:
                people[item['memberId']] ??
                ((item['key'] as String).startsWith('custom-')
                    ? tr('Actividad personalizada')
                    : tr('Sin asignar')),
            onTap: busy
                ? null
                : () => editActivity(people, item: item, editable: editable),
          ),
        if (editable) ...[
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              backgroundColor: AppTheme.leaf,
              foregroundColor: AppTheme.forest,
            ),
            onPressed: busy || items.length >= 100
                ? null
                : () => editActivity(people, editable: true),
            icon: const AppIcon(Symbol.plus, size: 18),
            label: Text(tr('Añadir actividad')),
          ),
          const SizedBox(height: 8),
          TextButton(
            onPressed: busy ? null : () => chooseActivities(false),
            child: Text(tr('Elegir actividades habituales')),
          ),
        ],
        if (error != null) ...[Text(error!), const SizedBox(height: 16)],
      ],
    );
  }
}

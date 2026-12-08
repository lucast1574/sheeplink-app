import 'package:flutter/material.dart';
import '../../../core/widgets/swipe_tab_view.dart';
import '../view_models/community_view_model.dart';
import 'attendance_view.dart';
import 'cell_planner.dart';
import 'cell_members_view.dart';
import 'cell_task_tabs.dart';
import 'cell_workspace_header.dart';

class CellWorkspace extends StatefulWidget {
  const CellWorkspace({super.key, required this.model});
  final CommunityViewModel model;
  @override
  State<CellWorkspace> createState() => _CellWorkspaceState();
}

class _CellWorkspaceState extends State<CellWorkspace>
    with SingleTickerProviderStateMixin {
  late final TabController tabs;
  int visibleTab = 0;
  bool plannerOpened = false;

  @override
  void initState() {
    super.initState();
    tabs = TabController(length: 3, vsync: this)..addListener(updateTab);
  }

  void updateTab() {
    if (tabs.index == visibleTab) return;
    setState(() {
      visibleTab = tabs.index;
      if (visibleTab == 1) plannerOpened = true;
    });
  }

  void selectTab(int index) {
    FocusManager.instance.primaryFocus?.unfocus();
    tabs.animateTo(index);
  }

  @override
  void dispose() {
    tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final model = widget.model;
      final panes = [
        AttendanceView(model: model, onPrepare: () => selectTab(1)),
        if (constraints.hasBoundedHeight || plannerOpened)
          CellPlanner(
            key: ValueKey(
              '${model.cell?.id}/${model.day}/${model.meetingRevision}',
            ),
            model: model,
            onPrepare: () => selectTab(1),
          )
        else
          const SizedBox.shrink(),
        CellMembersView(key: ValueKey(model.cell?.id), model: model),
      ];
      final body = constraints.hasBoundedHeight
          ? SwipeTabView(controller: tabs, children: panes)
          : Column(
              children: [
                for (var i = 0; i < panes.length; i++)
                  Visibility(
                    visible: visibleTab == i,
                    maintainState: true,
                    child: panes[i],
                  ),
              ],
            );
      return Material(
        type: MaterialType.transparency,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: constraints.hasBoundedHeight ? 20 : 0,
                ),
                child: CellWorkspaceHeader(
                  model: model,
                  compact:
                      constraints.hasBoundedHeight &&
                      constraints.maxHeight < 340,
                ),
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: constraints.hasBoundedHeight ? 12 : 0,
                ),
                child: CellTaskTabs(selected: visibleTab, onChanged: selectTab),
              ),
              if (constraints.hasBoundedHeight)
                Expanded(child: body)
              else ...[
                const SizedBox(height: 24),
                body,
              ],
            ],
          ),
        ),
      );
    },
  );
}

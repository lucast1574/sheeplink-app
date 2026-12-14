import '../../../../l10n/locale.dart';
import 'courses_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../../../../data/services/notification_service.dart';
import '../view_models/community_view_model.dart';
import '../../../core/widgets/app_icon.dart';
import '../../../core/widgets/feedback_panel.dart';
import '../../profile/views/profile_view.dart';
import 'cell_planner.dart';
import 'announcements_sheet.dart';
import 'today_view.dart';
import 'devotional_progress/devotional_progress_page.dart';

class CommunityShell extends StatefulWidget {
  const CommunityShell({
    super.key,
    required this.model,
    required this.notifications,
  });
  final CommunityViewModel model;
  final NotificationService notifications;
  @override
  State<CommunityShell> createState() => _CommunityShellState();
}

class _CommunityShellState extends State<CommunityShell>
    with WidgetsBindingObserver {
  int tab = 0;
  String? _roster;
  final _scroll = ScrollController();
  final _serviceKey = GlobalKey();
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.model.addListener(sync);
    widget.notifications.destination.addListener(openNotice);
    sync();
    WidgetsBinding.instance.addPostFrameCallback((_) => openNotice());
  }

  void sync() {
    final model = widget.model;
    if (model.session == null || model.busy) return;
    final signature =
        '$appLocale:${DateTime.now().day}:${model.personal.assignments.map((a) => '${a.id}/${a.confirmation}/${a.blocked}/${a.date}/${a.time}').join(',')}:${model.session!.id}:${model.cell?.id}:${model.members.map((m) => '${m.id}/${m.birthday}').join(',')}';
    if (signature == _roster) return;
    _roster = signature;
    syncNotifications();
  }

  Future<void> syncNotifications() => widget.notifications.synchronize(
    widget.model.members,
    widget.model.cell?.timezone ?? 'America/Lima',
    assignments: widget.model.personal.assignments,
  );

  Future<void> recheckNotifications() async {
    final notices = widget.notifications;
    if (notices.activating) return;
    if (await notices.refreshPermission() &&
        notices.enabled &&
        mounted &&
        widget.model.session != null) {
      await syncNotifications();
    }
  }

  void openNotice() {
    if (mounted && widget.notifications.destination.value != null) {
      final target = widget.notifications.destination.value;
      select(0);
      if (target == 'ranking') openProgress(context, widget.model);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted || !_scroll.hasClients) return;
        final service = _serviceKey.currentContext;
        if (target == 'service' && service != null) {
          Scrollable.ensureVisible(service, alignment: 0.15);
        } else {
          _scroll.jumpTo(0);
        }
      });
      widget.notifications.destination.value = null;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      recheckNotifications();
    }
    if (state == AppLifecycleState.resumed &&
        !widget.model.dirty &&
        !widget.model.pickingPhoto &&
        !widget.model.busy &&
        !widget.model.plannerBusy) {
      widget.model.refresh();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.model.removeListener(sync);
    widget.notifications.destination.removeListener(openNotice);
    _scroll.dispose();
    super.dispose();
  }

  Future<void> select(int index) async {
    if (index == tab || widget.model.plannerBusy) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() => tab = index);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  Widget navigationBar(
    int selected,
    bool showCourses,
    ValueChanged<int> onSelect,
  ) => NavigationBar(
    selectedIndex: selected,
    onDestinationSelected: onSelect,
    destinations: [
      NavigationDestination(icon: AppIcon(Symbol.home), label: tr('Hoy')),
      NavigationDestination(
        icon: AppIcon(Symbol.people),
        label: tr('Mi célula'),
      ),
      if (showCourses)
        NavigationDestination(icon: AppIcon(Symbol.book), label: tr('Cursos')),
      NavigationDestination(icon: AppIcon(Symbol.user), label: tr('Perfil')),
    ],
  );

  Widget notificationActivation() {
    final notices = widget.notifications;
    return ListenableBuilder(
      listenable: notices,
      builder: (context, _) {
        if (notices.enabled || !notices.canActivate) {
          return const SizedBox.shrink();
        }
        return Padding(
          padding: const EdgeInsets.only(bottom: 16),
          child: FeedbackPanel(
            notices.activationStatus ??
                tr(
                  "Recibe avisos de tu comunidad, recordatorios devocionales y mensajes de ánimo.",
                ),
            action: Padding(
              padding: const EdgeInsets.only(top: 8),
              child: FilledButton(
                onPressed: notices.activating
                    ? null
                    : () => notices.enable(
                        widget.model.members,
                        widget.model.cell?.timezone ?? 'America/Lima',
                        assignments: widget.model.personal.assignments,
                      ),
                child: Text(tr("Activar notificaciones")),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final permissions = model.session!.permissions;
    final teaches =
        permissions.contains('academy.teach') ||
        permissions.contains('academy.manage');
    final showCourses =
        teaches ||
        permissions.contains('courses.study') ||
        model.personal.courses.isNotEmpty;
    // Normalise when a refresh changes the set of visible destinations.
    final selectedTab = !showCourses && tab >= 2 ? 2 : tab;
    return PopScope(
      canPop: !model.dirty && !model.plannerBusy,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop && !model.plannerBusy) {
          await confirmDiscard(context).then((discard) {
            if (discard && context.mounted) SystemNavigator.pop();
          });
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              SvgPicture.asset(
                'assets/brand/mark.svg',
                colorFilter: const ColorFilter.mode(
                  Color(0xFF164F3B),
                  BlendMode.srcIn,
                ),
                width: 28,
                height: 28,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 10),
              const Text(
                'SheepLink',
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
              ),
            ],
          ),
          actions: [
            if (model.canReadAnnouncements)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: IconButton(
                  tooltip: tr("Mensajes y avisos"),
                  onPressed: () => showAnnouncementsSheet(context, model),
                  icon: Badge(
                    isLabelVisible: model.unreadAnnouncements > 0,
                    label: Text('${model.unreadAnnouncements}'),
                    child: const AppIcon(Symbol.bell, size: 22),
                  ),
                ),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: Stack(
            children: [
              Offstage(
                offstage: tab != 1,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 600),
                    child: CellWorkspace(model: model),
                  ),
                ),
              ),
              if (tab != 1)
                RefreshIndicator(
                  onRefresh: () async {
                    if (model.dirty && !await confirmDiscard(context)) return;
                    await model.refresh();
                    _roster = null;
                    sync();
                  },
                  child: ListView(
                    controller: _scroll,
                    physics: const AlwaysScrollableScrollPhysics(),
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 32),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 600),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              if (model.busy)
                                const LinearProgressIndicator(minHeight: 2),
                              if (model.error != null) ...[
                                FeedbackPanel(
                                  model.error!,
                                  error: true,
                                  action: TextButton(
                                    onPressed: model.busy
                                        ? null
                                        : () => model.refresh(),
                                    child: Text(tr("Reintentar")),
                                  ),
                                ),
                                const SizedBox(height: 16),
                              ],
                              if (model.notice != null) ...[
                                FeedbackPanel(model.notice!),
                                const SizedBox(height: 16),
                              ],
                              if (tab == 0) notificationActivation(),
                              switch (tab) {
                                0 => TodayView(
                                  serviceKey: _serviceKey,
                                  model: model,
                                  onAttendance: () => select(1),
                                ),
                                2 when showCourses => CoursesView(
                                  model: model,
                                  teaches: teaches,
                                  navigation: (routeContext) =>
                                      navigationBar(2, true, (index) {
                                        Navigator.of(routeContext).pop();
                                        select(index);
                                      }),
                                ),
                                _ => ProfileView(
                                  model: model,
                                  notifications: widget.notifications,
                                ),
                              },
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        bottomNavigationBar: navigationBar(
          selectedTab,
          showCourses,
          (index) => select(!showCourses && index == 2 ? 3 : index),
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';

/// Keeps form and scroll state when a tab moves out of view.
class SwipeTabView extends StatelessWidget {
  const SwipeTabView({
    super.key,
    required this.controller,
    required this.children,
  });

  final TabController controller;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) =>
      NotificationListener<ScrollStartNotification>(
        onNotification: (notification) {
          if (notification.depth == 0 &&
              notification.metrics.axis == Axis.horizontal &&
              notification.dragDetails != null) {
            FocusManager.instance.primaryFocus?.unfocus();
          }
          return false;
        },
        child: TabBarView(
          controller: controller,
          children: [for (final child in children) _RetainedPane(child: child)],
        ),
      );
}

class _RetainedPane extends StatefulWidget {
  const _RetainedPane({required this.child});

  final Widget child;

  @override
  State<_RetainedPane> createState() => _RetainedPaneState();
}

class _RetainedPaneState extends State<_RetainedPane>
    with AutomaticKeepAliveClientMixin<_RetainedPane> {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return widget.child;
  }
}

import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

Future<T?> showAppSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isDismissible = true,
}) => showModalBottomSheet<T>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: isDismissible,
  enableDrag: false,
  showDragHandle: false,
  backgroundColor: Colors.transparent,
  elevation: 0,
  builder: (_) => SwipeToCloseModal(
    child: Material(
      color: AppTheme.paper,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: double.infinity,
            height: 28,
            child: Center(
              child: Container(
                key: const ValueKey('app-sheet-drag-handle'),
                width: 32,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.muted,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ),
          Flexible(child: Builder(builder: builder)),
        ],
      ),
    ),
  ),
);

Future<T?> showAppDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) => showDialog<T>(
  context: context,
  barrierDismissible: barrierDismissible,
  builder: (_) => SwipeToCloseModal(child: Builder(builder: builder)),
);

class SwipeToCloseModal extends StatelessWidget {
  const SwipeToCloseModal({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Dismissible(
    key: const ValueKey('app-modal-swipe'),
    direction: DismissDirection.down,
    behavior: HitTestBehavior.deferToChild,
    dismissThresholds: const {DismissDirection.down: 0.2},
    resizeDuration: null,
    movementDuration: MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180),
    confirmDismiss: (_) async {
      if (ModalRoute.isCurrentOf(context) != true) return false;
      if (MediaQuery.viewInsetsOf(context).bottom > 0) {
        FocusScope.of(context).unfocus();
      } else {
        // maybePop respects a form's PopScope, unlike BottomSheet's onClosing.
        await Navigator.of(context).maybePop();
      }
      return false;
    },
    child: child,
  );
}

import '../data/services/store_updates.dart';
import 'required_update_gate.dart';
import 'package:flutter/material.dart';
import '../l10n/generated/app_localizations.dart';
import '../l10n/locale.dart';
import '../data/services/notification_service.dart';
import '../ui/core/theme/app_theme.dart';
import '../ui/features/auth/views/login_view.dart';
import '../ui/features/community/view_models/community_view_model.dart';
import '../ui/features/community/views/community_shell.dart';
import '../ui/features/community/views/workspace_picker.dart';

class SheeplinkApp extends StatelessWidget {
  const SheeplinkApp({
    super.key,
    required this.model,
    required this.notifications,
    this.storeUpdates,
  });
  final CommunityViewModel model;
  final NotificationService notifications;
  final StoreUpdates? storeUpdates;
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'SheepLink',
    builder: (context, child) => GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: storeUpdates != null
          ? RequiredUpdateGate(store: storeUpdates!, child: child!)
          : child,
    ),
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    supportedLocales: AppLocalizations.supportedLocales,
    localeListResolutionCallback: (locales, supported) =>
        resolveLocale(locales),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    home: ListenableBuilder(
      listenable: model,
      builder: (context, _) => model.restoring
          ? const Scaffold(body: Center(child: CircularProgressIndicator()))
          : model.session == null
          ? LoginView(model: model)
          : model.session!.needsWorkspace
          ? WorkspacePicker(model: model)
          : CommunityShell(model: model, notifications: notifications),
    ),
  );
}

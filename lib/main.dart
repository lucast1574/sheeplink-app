import 'package:flutter/foundation.dart';
import 'data/services/store_updates.dart';
import './l10n/locale.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'app/sheeplink_app.dart';
import 'data/repositories/community_repository.dart';
import 'data/services/api_client.dart';
import 'data/services/google_identity.dart';
import 'data/services/notification_service.dart';
import 'ui/features/community/view_models/community_view_model.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting();
  final repository = ApiCommunityRepository(ApiClient());
  final model = CommunityViewModel(
    repository,
    googleIdentity: FirebaseGoogleIdentity(),
  );
  final notifications = NotificationService(repository);
  try {
    await notifications.initialize();
  } catch (_) {
    notifications.status = tr(
      "No pudimos preparar los avisos. Puedes reintentarlo desde Perfil.",
    );
  }
  final platform = defaultTargetPlatform;
  runApp(
    SheeplinkApp(
      model: model,
      notifications: notifications,
      storeUpdates:
          kReleaseMode &&
              (platform == TargetPlatform.android ||
                  platform == TargetPlatform.iOS)
          ? StoreUpdates(platform)
          : null,
    ),
  );
  await model.restore();
}

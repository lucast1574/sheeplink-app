import 'package:flutter/services.dart';
import 'package:in_app_update_flutter/in_app_update_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

final playStoreListing = Uri.https('play.google.com', '/store/apps/details', {
  'id': 'app.sheeplink.sheeplink',
});
final _appStoreListing = Uri.https('apps.apple.com', '/app/id6829374579');
final appStoreReviewListing = _appStoreListing.replace(
  queryParameters: {'action': 'write-review'},
);

class StoreUpdates {
  StoreUpdates(this.platform);

  final TargetPlatform platform;
  final _plugin = InAppUpdateFlutter();

  Future<bool?> updateRequired() async {
    if (platform == TargetPlatform.iOS) {
      final info = await _plugin.checkUpdateIos();
      return info.updateAvailability == UpdateAvailabilityIos.updateAvailable;
    }
    final info = await _plugin.checkUpdateAndroid();
    return switch (info.updateAvailability) {
      UpdateAvailabilityAndroid.updateAvailable ||
      UpdateAvailabilityAndroid.developerTriggeredUpdateInProgress => true,
      UpdateAvailabilityAndroid.updateNotAvailable => false,
      UpdateAvailabilityAndroid.unknown => null,
    };
  }

  Future<bool> openUpdate() async {
    if (platform == TargetPlatform.android) {
      try {
        final result = await _plugin.startImmediateUpdateAndroid();
        if (result != UpdateResultAndroid.inAppUpdateFailed) return true;
      } on PlatformException {
        // Google Play can still offer the update from its listing.
      }
    }
    return launchUrl(
      platform == TargetPlatform.iOS ? _appStoreListing : playStoreListing,
      mode: LaunchMode.externalApplication,
    );
  }
}

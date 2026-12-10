import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:in_app_review/in_app_review.dart';

const _storage = FlutterSecureStorage();
const _lastRequestKey = 'devotional_review_requested_at';
const _reviewInterval = Duration(days: 30);

/// Record attempts locally. The stores own the prompt and keep ratings private.
Future<void> requestDevotionalReview({
  required bool Function() canPrompt,
}) async {
  if (defaultTargetPlatform != TargetPlatform.android &&
      defaultTargetPlatform != TargetPlatform.iOS) {
    return;
  }
  try {
    final lastRequest = DateTime.tryParse(
      await _storage.read(key: _lastRequestKey) ?? '',
    );
    final now = DateTime.now().toUtc();
    if (lastRequest != null && now.difference(lastRequest) < _reviewInterval) {
      return;
    }

    final review = InAppReview.instance;
    if (!canPrompt() || !await review.isAvailable() || !canPrompt()) return;

    await _storage.write(key: _lastRequestKey, value: now.toIso8601String());
    if (canPrompt()) await review.requestReview();
  } on PlatformException {
    // A store or storage failure must never interrupt the devotional flow.
  } on MissingPluginException {
    // Platform services can be unavailable in previews and local tests.
  }
}

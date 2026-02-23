import 'package:flutter/foundation.dart';

/// Push notification bootstrap placeholder.
///
/// For production push delivery, wire Firebase Cloud Messaging credentials
/// and native platform setup, then replace this implementation.
class PushNotifications {
  Future<void> init() async {
    debugPrint('[PushNotifications] initialized (scaffold mode)');
  }
}

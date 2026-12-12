import 'package:flutter/foundation.dart';

import 'notification_repository.dart';
import 'server_notification_repository.dart';

/// The unread count behind the bell that every header carries.
///
/// The bell is drawn once, by the shared top bar, so the number lives here
/// instead of in each screen: the screens that already load it (the dashboard
/// and the nutrition tab) refresh this, and every header shows the same count.
class NotificationBellState {
  NotificationBellState({NotificationRepository? repository})
    : repository = repository ?? ServerNotificationRepository();

  /// The instance the app uses. A screen that takes its own repository in
  /// tests puts it here, so the bell it draws opens that one.
  static NotificationBellState instance = NotificationBellState();

  /// The inbox the bell opens, and where the count comes from.
  NotificationRepository repository;

  /// How many notifications are unread. Zero until a request answers.
  final ValueNotifier<int> unread = ValueNotifier<int>(0);

  bool _inFlight = false;

  /// Reads the count again. A second call while one is running is folded into
  /// it, so a screen that reloads twice sends one request.
  Future<void> refresh() async {
    if (_inFlight) return;
    _inFlight = true;
    try {
      final int count = await repository.unreadCount();
      unread.value = count;
    } catch (_) {
      // No account, no server, or a refused call: the bell keeps the number it
      // had rather than showing one the app cannot back up.
    } finally {
      _inFlight = false;
    }
  }
}

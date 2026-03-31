import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Thin wrapper around flutter_local_notifications.
/// Call [init] once at app startup before using [show] or [cancel].
class LocalNotificationService {
  LocalNotificationService._();

  static final _plugin = FlutterLocalNotificationsPlugin();

  // ── Channel constants ──────────────────────────────────────────────────────

  static const _channelId = 'kitchen_track_alerts';
  static const _channelName = 'Kitchen Alerts';
  static const _channelDesc = 'Stock and expiry alerts for Pantry Atlas';

  // ── Notification IDs (one per type, so they overwrite each other) ──────────

  static const idExpired = 1001;
  static const idCritical = 1002;
  static const idLowStock = 1003;

  // ── Init ───────────────────────────────────────────────────────────────────

  static Future<void> init() async {
    const android = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iOS = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: android, iOS: iOS),
    );

    // Android 13+ — request POST_NOTIFICATIONS at runtime
    await _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >()
        ?.requestNotificationsPermission();
  }

  // ── Show ───────────────────────────────────────────────────────────────────

  /// Shows (or updates) a notification.
  /// Using the same [id] replaces the previous notification of that type.
  static Future<void> show({
    required int id,
    required String title,
    required String body,
  }) async {
    await _plugin.show(
      id,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.high,
          priority: Priority.high,
          playSound: true,
          enableVibration: true,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
    );
  }

  /// Cancels a specific notification by [id].
  static Future<void> cancel(int id) => _plugin.cancel(id);

  /// Cancels all active notifications.
  static Future<void> cancelAll() => _plugin.cancelAll();
}

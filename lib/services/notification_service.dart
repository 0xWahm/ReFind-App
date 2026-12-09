import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Phone notifications (shown while the app is open or in the background).
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  /// Called with the payload ("chat:<id>" or "match:<reportId>") when a
  /// notification is tapped.
  static void Function(String payload)? onTap;

  final _plugin = FlutterLocalNotificationsPlugin();
  bool _ready = false;
  int _id = 0;

  Future<void> init() async {
    try {
      const android = AndroidInitializationSettings('@mipmap/ic_launcher');
      await _plugin.initialize(
        const InitializationSettings(android: android),
        onDidReceiveNotificationResponse: (response) {
          final payload = response.payload;
          if (payload != null && payload.isNotEmpty) onTap?.call(payload);
        },
      );
      await _plugin
          .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin>()
          ?.requestNotificationsPermission();
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  Future<void> show(String title, String body, {String? payload}) async {
    if (!_ready) return;
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'refind_alerts',
        'ReFind alerts',
        channelDescription: 'New messages and possible matches',
        importance: Importance.high,
        priority: Priority.high,
      ),
    );
    try {
      await _plugin.show(_id++, title, body, details, payload: payload);
    } catch (_) {}
  }
}

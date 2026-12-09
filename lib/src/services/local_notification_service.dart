import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Reusable wrapper around [FlutterLocalNotificationsPlugin] with default
/// Android high-importance channel setup.
class LocalNotificationService {
  /// Creates a [LocalNotificationService].
  LocalNotificationService([FlutterLocalNotificationsPlugin? plugin])
    : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  final FlutterLocalNotificationsPlugin _plugin;

  static const _defaultChannel = AndroidNotificationChannel(
    'high_importance_channel',
    'High Importance Notifications',
    description: 'Used for important notifications.',
    importance: Importance.high,
  );

  /// Initializes the local notification plugin and creates the Android channel.
  Future<void> init({
    String androidIcon = '@mipmap/ic_launcher',
    AndroidNotificationChannel channel = _defaultChannel,
    DidReceiveNotificationResponseCallback? onNotificationResponse,
  }) async {
    final androidSettings = AndroidInitializationSettings(androidIcon);
    const darwinSettings = DarwinInitializationSettings();
    final settings = InitializationSettings(
      android: androidSettings,
      iOS: darwinSettings,
      macOS: darwinSettings,
    );

    await _plugin.initialize(
      settings: settings,
      onDidReceiveNotificationResponse: onNotificationResponse,
    );
    final androidImpl = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    await androidImpl?.requestNotificationsPermission();
    await androidImpl?.createNotificationChannel(channel);
  }

  /// Displays a local notification immediately.
  Future<void> show({
    required int id,
    required String title,
    required String body,
    String? payload,
    AndroidNotificationChannel channel = _defaultChannel,
  }) {
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        channel.id,
        channel.name,
        channelDescription: channel.description,
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: const DarwinNotificationDetails(),
      macOS: const DarwinNotificationDetails(),
    );

    return _plugin.show(
      id: id,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );
  }

  /// Cancels a specific notification by [id].
  Future<void> cancel(int id) => _plugin.cancel(id: id);

  /// Cancels all active notifications.
  Future<void> cancelAll() => _plugin.cancelAll();
}

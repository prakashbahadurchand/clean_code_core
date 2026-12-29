import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';

import '../../loggers/flutter_logger.dart';

/// Background message handler callback for FCM. Must be a top-level function.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  FlutterLogger.info(
    'Handling background FCM message: ${message.messageId}',
    tag: 'MESSAGING',
  );
}

/// Firebase Cloud Messaging (FCM) Manager for handling permissions, FCM tokens, topics,
/// and foreground / background message streams.
class FirebaseCloudMessagingManager {
  FirebaseCloudMessagingManager._();

  static final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  static StreamSubscription<RemoteMessage>? _foregroundMessageSubscription;
  static StreamSubscription<RemoteMessage>? _messageOpenedAppSubscription;

  /// Initializes FCM setup, registers background handler, and requests permissions.
  static Future<NotificationSettings> initialize({
    void Function(RemoteMessage message)? onForegroundMessage,
    void Function(RemoteMessage message)? onMessageOpenedApp,
    BackgroundMessageHandler onBackgroundMessage =
        firebaseMessagingBackgroundHandler,
  }) async {
    final settings = await requestPermission();

    // Register background message handler
    FirebaseMessaging.onBackgroundMessage(onBackgroundMessage);

    // Cancel existing listeners before re-subscribing
    _foregroundMessageSubscription?.cancel();
    _messageOpenedAppSubscription?.cancel();

    // Listen to foreground messages
    _foregroundMessageSubscription = FirebaseMessaging.onMessage.listen((
      RemoteMessage message,
    ) {
      FlutterLogger.info(
        'Foreground FCM message received: ${message.notification?.title}',
        tag: 'MESSAGING',
      );
      onForegroundMessage?.call(message);
    });

    // Listen to messages opened when app is in background/terminated
    _messageOpenedAppSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (RemoteMessage message) {
        FlutterLogger.info(
          'App opened via FCM notification: ${message.notification?.title}',
          tag: 'MESSAGING',
        );
        onMessageOpenedApp?.call(message);
      },
    );

    return settings;
  }

  /// Cancels active message stream subscriptions.
  static void dispose() {
    unawaited(_foregroundMessageSubscription?.cancel());
    _foregroundMessageSubscription = null;
    unawaited(_messageOpenedAppSubscription?.cancel());
    _messageOpenedAppSubscription = null;
  }

  /// Requests notification permissions on iOS / macOS / Web / Android 13+.
  static Future<NotificationSettings> requestPermission() async {
    final settings = await _messaging.requestPermission();
    FlutterLogger.info(
      'FCM Notification Permission status: ${settings.authorizationStatus}',
      tag: 'MESSAGING',
    );
    return settings;
  }

  /// Registers the current app instance with Firebase Cloud Messaging.
  ///
  /// Once registration completes, [onRegistered] emits the Firebase
  /// Installation ID (FID) that can be used as the direct-send target.
  static Future<void> register({
    String? vapidKey,
    String? serviceWorkerScriptPath,
  }) async {
    try {
      await _messaging.register(
        vapidKey: vapidKey,
        serviceWorkerScriptPath: serviceWorkerScriptPath,
      );
      FlutterLogger.info('FCM registration requested', tag: 'MESSAGING');
    } catch (e) {
      FlutterLogger.error('Failed to register FCM: $e', tag: 'MESSAGING');
    }
  }

  /// Listens to FCM registration events (emits the Firebase Installation ID).
  static Stream<String> get onRegistered => _messaging.onRegistered;

  /// Subscribes to a pub/sub notification topic. Returns false on failure.
  static Future<bool> subscribeToTopic(String topic) async {
    try {
      await _messaging.subscribeToTopic(topic);
      FlutterLogger.info('Subscribed to FCM topic: $topic', tag: 'MESSAGING');
      return true;
    } catch (e) {
      FlutterLogger.error(
        'Failed to subscribe to topic: $topic: $e',
        tag: 'MESSAGING',
      );
      return false;
    }
  }

  /// Unsubscribes from a notification topic. Returns false on failure.
  static Future<bool> unsubscribeFromTopic(String topic) async {
    try {
      await _messaging.unsubscribeFromTopic(topic);
      FlutterLogger.info(
        'Unsubscribed from FCM topic: $topic',
        tag: 'MESSAGING',
      );
      return true;
    } catch (e) {
      FlutterLogger.error(
        'Failed to unsubscribe from topic: $topic: $e',
        tag: 'MESSAGING',
      );
      return false;
    }
  }

  /// Retrieves the initial message if the app was launched from a terminated state.
  static Future<RemoteMessage?> getInitialMessage() async {
    return _messaging.getInitialMessage();
  }
}

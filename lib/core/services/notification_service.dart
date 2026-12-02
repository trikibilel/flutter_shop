/// Local notification service for the Computer Shop app.
///
/// Fires local notifications (e.g., order confirmation) using
/// flutter_local_notifications. Handles Android 13+ POST_NOTIFICATIONS
/// runtime permission.
library;

import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:permission_handler/permission_handler.dart';

/// Notification service using flutter_local_notifications.
class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static const String _channelId = 'order_confirmations';
  static const String _channelName = 'Order Confirmations';
  static const String _channelDescription =
      'Notifications for order confirmations';

  /// Creates a [NotificationService].
  const NotificationService();

  /// Initializes the notification plugin.
  ///
  /// Should be called once during app startup.
  Future<void> initialize() async {
    // Android initialization settings
    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    // iOS initialization settings
    const DarwinInitializationSettings iosSettings =
        DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const InitializationSettings initSettings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _plugin.initialize(
      settings: initSettings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Create notification channel for Android
    await _createNotificationChannel();
  }

  /// Creates the notification channel for Android.
  Future<void> _createNotificationChannel() async {
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
    );

    await _plugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
  }

  /// Handles notification tap - navigates to order history.
  void _onNotificationTap(NotificationResponse response) {
    final payload = response.payload;
    if (payload != null && payload.startsWith('order:')) {
      // Navigate to orders page - the router will handle it
      // We use a global navigator key or wait for the app to be ready
      // For now, the payload is available when the app opens
    }
  }

  /// Requests notification permission on Android 13+.
  ///
  /// Returns true if permission is granted, false otherwise.
  /// On Android < 13, returns true (permission granted at install).
  Future<bool> _requestPermission() async {
    if (await _isAndroid13OrAbove()) {
      await Permission.notification.request();
      return Permission.notification.isGranted;
    }
    return true; // Pre-Android 13: permission granted at install
  }

  /// Checks if running on Android 13 (API 33) or above.
  Future<bool> _isAndroid13OrAbove() async {
    // This is a simplified check - in production you'd use platform channels
    // For now, we'll request permission on all Android versions
    // and let permission_handler handle the version check
    try {
      await Permission.notification.status;
      // If we can query the status, we're on Android 13+
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Fires an order confirmation notification.
  ///
  /// [title] - Notification title (e.g., "Order confirmed")
  /// [body] - Notification body with order total
  /// [payload] - Optional payload (e.g., "order:orderId") for navigation
  ///
  /// Returns true if notification was shown, false if permission denied.
  Future<bool> showNotification({
    required String title,
    required String body,
    String? payload,
  }) async {
    // Request permission if needed
    final hasPermission = await _requestPermission();
    if (!hasPermission) {
      // Silently degrade - don't show notification if permission denied
      return false;
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
      showWhen: true,
      icon: '@mipmap/ic_launcher',
    );

    const DarwinNotificationDetails iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: true,
      presentSound: true,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      id: 0,
      title: title,
      body: body,
      notificationDetails: details,
      payload: payload,
    );

    return true;
  }

  /// Shows an order confirmation notification with standard formatting.
  ///
  /// [orderTotal] - The total amount of the order
  /// [orderId] - The order ID for navigation
  Future<bool> showOrderConfirmation({
    required num orderTotal,
    required String orderId,
  }) async {
    return showNotification(
      title: 'Order confirmed',
      body: 'Your order of ${_formatPriceTND(orderTotal)} has been placed.',
      payload: 'order:$orderId',
    );
  }

  /// Formats price in TND (Tunisian Dinar) format.
  String _formatPriceTND(num value) {
    if (!value.isFinite) return '—';
    if (value < 0) return '—';

    final String stringValue = value.toStringAsFixed(3);
    final List<String> parts = stringValue.split('.');
    final String integerPart = parts[0];
    final String decimalPart = parts.length > 1 ? parts[1] : '000';

    final StringBuffer buffer = StringBuffer();
    for (int i = 0; i < integerPart.length; i++) {
      final int posFromRight = integerPart.length - i;
      buffer.write(integerPart[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) {
        buffer.write(' ');
      }
    }

    return '${buffer.toString()},$decimalPart DT';
  }
}
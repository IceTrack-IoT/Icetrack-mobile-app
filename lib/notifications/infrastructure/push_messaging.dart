import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

import '../../firebase_options.dart';

/// Id of the high-importance Android channel. Must match
/// `com.google.firebase.messaging.default_notification_channel_id` in AndroidManifest.xml.
const String kPushChannelId = 'icetrack_alerts';

/// Runs in a background isolate when a data/notification push arrives with the app closed or
/// in the background. FCM already shows `notification` payloads by itself; this only logs.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('[FCM] background message ${message.messageId} data=${message.data}');
}

/// FCM topic names only allow [a-zA-Z0-9-_.~%]; anything else (spaces, `/`, accents) becomes `_`.
String sanitizeTopic(String raw) =>
    raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9\-_.~%]+'), '_');

/// Topics of a signed-in user: their role only, for general notices without personal data.
/// Anyone with the app's Firebase configuration can join a topic, so personal notices go to the
/// device token registered with the backend, never to a topic.
List<String> pushTopicsFor({required String role}) => [sanitizeTopic('role_$role')];

/// Topic of one account, subscribed by earlier versions of the app and never used by the backend;
/// left on sign-in so nobody keeps listening to it.
String retiredUserTopic(int userId) => sanitizeTopic('user_$userId');

/// Push message received from Firebase Cloud Messaging. The backend sends
/// `notification_id`, `type`, `severity` and, when present, `equipment_id` and `alert_id`.
class PushMessage {
  const PushMessage({
    this.notificationId,
    this.type,
    this.equipmentId,
    this.thresholdChangeRequestId,
    this.title,
    this.body,
  });

  factory PushMessage.fromRemote(RemoteMessage message) =>
      PushMessage.fromData(message.data, title: message.notification?.title, body: message.notification?.body);

  factory PushMessage.fromData(Map<String, dynamic> data, {String? title, String? body}) {
    return PushMessage(
      notificationId: int.tryParse('${data['notification_id'] ?? ''}'),
      type: data['type'] as String?,
      equipmentId: int.tryParse('${data['equipment_id'] ?? ''}'),
      thresholdChangeRequestId: int.tryParse('${data['threshold_change_request_id'] ?? ''}'),
      title: title,
      body: body,
    );
  }

  final int? notificationId;
  final String? type;
  final int? equipmentId;

  /// Only on a `THRESHOLD_CHANGE_REQUEST` push, from backends that send it.
  final int? thresholdChangeRequestId;
  final String? title;
  final String? body;
}

/// Wrapper of the Firebase Messaging SDK (permission, token and incoming messages).
class PushMessaging {
  final FirebaseMessaging _messaging = FirebaseMessaging.instance;
  final FlutterLocalNotificationsPlugin _local = FlutterLocalNotificationsPlugin();
  final StreamController<PushMessage> _localTaps = StreamController<PushMessage>.broadcast();
  bool _localReady = false;

  static const AndroidNotificationChannel _channel = AndroidNotificationChannel(
    kPushChannelId,
    'IceTrack alerts',
    description: 'Alerts and work orders for maintenance technicians',
    importance: Importance.max,
  );

  bool get _isAndroid => defaultTargetPlatform == TargetPlatform.android;

  /// Creates the high-importance channel and lets iOS show banners in the foreground.
  Future<void> initLocalNotifications() async {
    if (_localReady) return;
    await _local.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(requestAlertPermission: false, requestBadgePermission: false, requestSoundPermission: false),
      ),
      onDidReceiveNotificationResponse: (response) {
        final payload = response.payload;
        if (payload == null) return;
        _localTaps.add(PushMessage.fromData(Map<String, dynamic>.from(jsonDecode(payload) as Map)));
      },
    );
    await _local.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.createNotificationChannel(_channel);
    await _messaging.setForegroundNotificationPresentationOptions(alert: true, badge: true, sound: true);
    _localReady = true;
  }

  /// Heads-up banner for a push received while the app is open (Android does not draw it).
  Future<void> showLocal(RemoteMessage message) async {
    if (!_isAndroid) return;
    await initLocalNotifications();
    final notification = message.notification;
    await _local.show(
      id: message.hashCode,
      title: notification?.title ?? 'IceTrack',
      body: notification?.body,
      notificationDetails: NotificationDetails(
        android: AndroidNotificationDetails(
          _channel.id,
          _channel.name,
          channelDescription: _channel.description,
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }

  /// Subscribes this phone to [topics] (names are sanitized for FCM).
  Future<void> subscribeTopics(Iterable<String> topics) async {
    for (final topic in topics.map(sanitizeTopic)) {
      await _messaging.subscribeToTopic(topic);
      debugPrint('[FCM] subscribed to topic "$topic"');
    }
  }

  Future<void> unsubscribeTopics(Iterable<String> topics) async {
    for (final topic in topics.map(sanitizeTopic)) {
      await _messaging.unsubscribeFromTopic(topic);
      debugPrint('[FCM] unsubscribed from topic "$topic"');
    }
  }

  String get platform => defaultTargetPlatform == TargetPlatform.iOS ? 'IOS' : 'ANDROID';

  /// Asks for the notification permission (Android 13+ and iOS show a dialog).
  Future<bool> requestPermission() async {
    final settings = await _messaging.requestPermission(alert: true, badge: true, sound: true);
    return _allowed(settings.authorizationStatus);
  }

  Future<bool> isAllowed() async => _allowed((await _messaging.getNotificationSettings()).authorizationStatus);

  // The backend sends with registration tokens (Firebase Admin multicast). The newer
  // register()/onRegistered API returns an installation ID (FID) for direct-send,
  // which the backend does not support yet, so the token API is kept on purpose.
  // ignore: deprecated_member_use
  Future<String?> token() async {
    // ignore: deprecated_member_use
    final token = await _messaging.getToken();
    debugPrint('[FCM] token: $token');
    return token;
  }

  // ignore: deprecated_member_use
  Stream<String> get onTokenRefresh => _messaging.onTokenRefresh;

  /// Messages that arrive while the app is open (Android does not show them by itself).
  Stream<PushMessage> get onForeground => FirebaseMessaging.onMessage.map((message) {
        debugPrint('[FCM] foreground message ${message.messageId}');
        unawaited(showLocal(message));
        return PushMessage.fromRemote(message);
      });

  /// The technician tapped a push while the app was in the background.
  Stream<PushMessage> get onOpened => _mergeTaps(FirebaseMessaging.onMessageOpenedApp.map(PushMessage.fromRemote));

  Stream<PushMessage> _mergeTaps(Stream<PushMessage> remote) {
    late StreamController<PushMessage> out;
    final subs = <StreamSubscription<PushMessage>>[];
    out = StreamController<PushMessage>(
      onListen: () {
        subs.add(remote.listen(out.add));
        subs.add(_localTaps.stream.listen(out.add));
      },
      onCancel: () => Future.wait(subs.map((s) => s.cancel())),
    );
    return out.stream;
  }

  /// The push that opened the app when it was closed, if any.
  Future<PushMessage?> initialMessage() async {
    final message = await _messaging.getInitialMessage();
    return message == null ? null : PushMessage.fromRemote(message);
  }

  bool _allowed(AuthorizationStatus status) =>
      status == AuthorizationStatus.authorized || status == AuthorizationStatus.provisional;
}

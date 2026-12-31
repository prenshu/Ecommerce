import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:http/http.dart' as http;

import '../firebase_options.dart';
import '../models/models.dart';

/// Top-level FCM background handler (runs in an isolated engine when the app is
/// backgrounded or terminated on Android/iOS).
@pragma('vm:entry-point')
Future<void> snapMartBackgroundMessageHandler(RemoteMessage message) async {
  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (_) {
    // Firebase may already be initialized in this isolate.
  }
  // Notification payloads (`notification: { title, body }`) are rendered
  // automatically by the OS tray when backgrounded/killed.
  // Data-only payloads are displayed locally so nothing is silently missed.
  if (message.notification == null && message.data.isNotEmpty) {
    final title = (message.data['title'] ?? '').toString().trim();
    final body = (message.data['body'] ?? '').toString().trim();
    if (title.isEmpty && body.isEmpty) return;
    final fln = FlutterLocalNotificationsPlugin();
    await fln.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings('@mipmap/ic_launcher'),
        iOS: DarwinInitializationSettings(),
      ),
    );
    await fln.show(
      id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
      title: title,
      body: body,
      notificationDetails: const NotificationDetails(
        android: AndroidNotificationDetails(
          PushNotificationService.channelId,
          PushNotificationService.channelName,
          channelDescription: PushNotificationService.channelDescription,
          importance: Importance.max,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      payload: jsonEncode(message.data),
    );
  }
}

/// Manages Firebase Cloud Messaging (FCM) tokens, topic subscriptions, local
/// system-tray notifications, and HTTP dispatch to the free Cloudflare Worker.
class PushNotificationService {
  PushNotificationService._();
  static final PushNotificationService instance = PushNotificationService._();

  static const String channelId = 'snapmart_high_importance';
  static const String channelName = 'SnapMart Alerts';
  static const String channelDescription =
      'Order updates, seller approvals, payouts, restock alerts & flash deals';

  static const String topicAll = 'snapmart_all';
  static const String topicAdmin = 'snapmart_admin';
  static const String topicPromos = 'snapmart_promos';

  /// Converts any Firebase UID into a valid FCM topic segment.
  static String userTopic(String uid) {
    final clean = uid.replaceAll(RegExp(r'[^a-zA-Z0-9\-_.~%]'), '_');
    return 'user_$clean';
  }

  final FlutterLocalNotificationsPlugin _local =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  bool _messagingReady = false;
  String? _currentToken;
  String? _subscribedUserTopic;
  StreamSubscription<RemoteMessage>? _onMsgSub;
  StreamSubscription<RemoteMessage>? _onOpenSub;
  StreamSubscription<String>? _tokenRefreshSub;

  void Function(Map<String, dynamic> data)? _onTapPayload;
  void Function(String title, String body, Map<String, dynamic> data)?
      _onForegroundMessage;

  bool get _supportsMobilePush {
    if (kIsWeb) return false;
    return Platform.isAndroid || Platform.isIOS;
  }

  Future<void> initialize({
    required void Function(Map<String, dynamic> data) onTapPayload,
    void Function(String title, String body, Map<String, dynamic> data)?
        onForegroundMessage,
  }) async {
    _onTapPayload = onTapPayload;
    _onForegroundMessage = onForegroundMessage;
    if (_initialized || !_supportsMobilePush) return;
    _initialized = true;

    try {
      await _local.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings('@mipmap/ic_launcher'),
          iOS: DarwinInitializationSettings(
            requestAlertPermission: true,
            requestBadgePermission: true,
            requestSoundPermission: true,
          ),
        ),
        onDidReceiveNotificationResponse: (resp) {
          final raw = resp.payload;
          if (raw == null || raw.isEmpty) return;
          try {
            final parsed = jsonDecode(raw);
            if (parsed is Map) {
              _onTapPayload?.call(Map<String, dynamic>.from(parsed));
            }
          } catch (_) {}
        },
      );

      final androidPlugin = _local.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await androidPlugin?.createNotificationChannel(
        const AndroidNotificationChannel(
          channelId,
          channelName,
          description: channelDescription,
          importance: Importance.max,
          playSound: true,
          enableVibration: true,
        ),
      );
      await androidPlugin?.requestNotificationsPermission();

      final fcm = FirebaseMessaging.instance;
      await fcm.requestPermission(
        alert: true,
        badge: true,
        sound: true,
      );
      await fcm.setForegroundNotificationPresentationOptions(
        alert: true,
        badge: true,
        sound: true,
      );

      _messagingReady = true;

      _onMsgSub?.cancel();
      _onMsgSub = FirebaseMessaging.onMessage.listen((msg) {
        final title = (msg.notification?.title ?? msg.data['title'] ?? '')
            .toString()
            .trim();
        final body = (msg.notification?.body ?? msg.data['body'] ?? '')
            .toString()
            .trim();
        final data = Map<String, dynamic>.from(msg.data);
        if (title.isEmpty && body.isEmpty) return;
        _onForegroundMessage?.call(title, body, data);
        // Display system-tray banner on Android even while foregrounded
        if (Platform.isAndroid) {
          showLocalNotification(title: title, body: body, data: data);
        }
      });

      _onOpenSub?.cancel();
      _onOpenSub = FirebaseMessaging.onMessageOpenedApp.listen((msg) {
        _onTapPayload?.call(Map<String, dynamic>.from(msg.data));
      });

      final initial = await fcm.getInitialMessage();
      if (initial != null && initial.data.isNotEmpty) {
        _onTapPayload?.call(Map<String, dynamic>.from(initial.data));
      }
    } catch (e) {
      debugPrint('PushNotificationService init skipped: $e');
    }
  }

  Future<void> showLocalNotification({
    required String title,
    required String body,
    Map<String, dynamic>? data,
  }) async {
    if (!_supportsMobilePush || !_initialized) return;
    try {
      await _local.show(
        id: DateTime.now().millisecondsSinceEpoch.remainder(1 << 30),
        title: title,
        body: body,
        notificationDetails: const NotificationDetails(
          android: AndroidNotificationDetails(
            channelId,
            channelName,
            channelDescription: channelDescription,
            importance: Importance.max,
            priority: Priority.high,
            icon: '@mipmap/ic_launcher',
          ),
          iOS: DarwinNotificationDetails(
            presentAlert: true,
            presentBadge: true,
            presentSound: true,
          ),
        ),
        payload: data == null ? null : jsonEncode(data),
      );
    } catch (_) {}
  }

  /// Syncs this device's FCM token to Firestore and keeps role/user/promo topics
  /// accurately aligned so pushes work even when the app is closed or killed.
  Future<void> syncUser(AppUser user, {required bool firebaseReady}) async {
    if (!_supportsMobilePush || !_messagingReady || !firebaseReady) return;
    try {
      final fcm = FirebaseMessaging.instance;
      // `register()`/`onRegistered` uses FID which is opt-in on native; keep
      // standard FCM registration tokens for direct compatibility with FCM v1.
      // ignore: deprecated_member_use
      final token = await fcm.getToken();
      if (token != null && token.isNotEmpty) {
        _currentToken = token;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
              'fcmTokens': FieldValue.arrayUnion([token]),
            }, SetOptions(merge: true))
            .catchError((_) {});
      }

      _tokenRefreshSub?.cancel();
      // ignore: deprecated_member_use
      _tokenRefreshSub = fcm.onTokenRefresh.listen((newToken) async {
        _currentToken = newToken;
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
              'fcmTokens': FieldValue.arrayUnion([newToken]),
            }, SetOptions(merge: true))
            .catchError((_) {});
      });

      final nextUserTopic = userTopic(user.uid);
      if (_subscribedUserTopic != null &&
          _subscribedUserTopic != nextUserTopic) {
        await fcm.unsubscribeFromTopic(_subscribedUserTopic!).catchError((_) {});
      }
      _subscribedUserTopic = nextUserTopic;

      await fcm.subscribeToTopic(topicAll).catchError((_) {});
      await fcm.subscribeToTopic(nextUserTopic).catchError((_) {});

      if (user.isAdmin) {
        await fcm.subscribeToTopic(topicAdmin).catchError((_) {});
        await fcm.unsubscribeFromTopic(topicPromos).catchError((_) {});
      } else {
        await fcm.unsubscribeFromTopic(topicAdmin).catchError((_) {});
        if (!user.isSeller && user.promoAlerts) {
          await fcm.subscribeToTopic(topicPromos).catchError((_) {});
        } else {
          await fcm.unsubscribeFromTopic(topicPromos).catchError((_) {});
        }
      }
    } catch (e) {
      debugPrint('FCM sync failed: $e');
    }
  }

  /// Detaches this device from the signing-out user's topics & Firestore token
  /// array so a new account on the same phone never receives previous alerts.
  Future<void> detachUser(AppUser? user, {required bool firebaseReady}) async {
    _tokenRefreshSub?.cancel();
    _tokenRefreshSub = null;
    if (!_supportsMobilePush || !_messagingReady) return;
    try {
      final fcm = FirebaseMessaging.instance;
      if (_subscribedUserTopic != null) {
        await fcm.unsubscribeFromTopic(_subscribedUserTopic!).catchError((_) {});
        _subscribedUserTopic = null;
      }
      await fcm.unsubscribeFromTopic(topicAdmin).catchError((_) {});
      await fcm.unsubscribeFromTopic(topicPromos).catchError((_) {});
      if (firebaseReady && user != null && _currentToken != null) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .set({
              'fcmTokens': FieldValue.arrayRemove([_currentToken]),
            }, SetOptions(merge: true))
            .catchError((_) {});
      }
    } catch (_) {}
  }

  /// Sends a push payload through your free Cloudflare Worker endpoint (which
  /// securely holds the Firebase Service Account key and calls FCM HTTP v1).
  Future<String?> sendViaWorker({
    required String workerUrl,
    String sharedSecret = '',
    required String topic,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    final trimmed = workerUrl.trim();
    if (trimmed.isEmpty) {
      return 'Push Worker URL is not configured yet.';
    }
    final uri = Uri.tryParse(
      trimmed.endsWith('/send')
          ? trimmed
          : '${trimmed.endsWith('/') ? trimmed.substring(0, trimmed.length - 1) : trimmed}/send',
    );
    if (uri == null || !uri.hasScheme) {
      return 'Push Worker URL is invalid.';
    }
    try {
      final headers = <String, String>{
        'Content-Type': 'application/json',
        if (sharedSecret.trim().isNotEmpty)
          'X-SnapMart-Secret': sharedSecret.trim(),
      };
      final resp = await http
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'topic': topic,
              'title': title,
              'body': body,
              'data': {
                'title': title,
                'body': body,
                ...?data,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        return null;
      }
      return 'Worker returned HTTP ${resp.statusCode}: ${resp.body}';
    } catch (e) {
      return 'Push request failed: $e';
    }
  }

  void dispose() {
    _onMsgSub?.cancel();
    _onOpenSub?.cancel();
    _tokenRefreshSub?.cancel();
  }
}

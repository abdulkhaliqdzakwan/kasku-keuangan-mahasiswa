import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

class KasKuNotice {
  const KasKuNotice({
    required this.title,
    required this.body,
    required this.receivedAt,
    this.id,
  });
  final String title;
  final String body;
  final DateTime receivedAt;
  final String? id;
}

class NotificationService extends ChangeNotifier {
  final List<KasKuNotice> _notices = [];
  StreamSubscription<RemoteMessage>? _foreground;
  StreamSubscription<RemoteMessage>? _opened;
  String? _status;
  bool _disposed = false;
  bool _started = false;

  List<KasKuNotice> get notices => List.unmodifiable(_notices);
  String? get status => _status;

  Future<void> start() async {
    if (_started || kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      return;
    }
    _started = true;
    try {
      _foreground = FirebaseMessaging.onMessage.listen(_receive);
      _opened = FirebaseMessaging.onMessageOpenedApp.listen(_receive);
      final initial = await FirebaseMessaging.instance.getInitialMessage();
      if (initial != null && !_disposed) _receive(initial);
    } catch (error) {
      if (!_disposed) {
        _status = 'Notifikasi belum tersedia: $error';
        notifyListeners();
      }
    }
  }

  Future<void> requestPermission() async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) {
      _status = 'Fitur ini tersedia di Android.';
      notifyListeners();
      return;
    }
    try {
      final result = await FirebaseMessaging.instance.requestPermission();
      _status = result.authorizationStatus == AuthorizationStatus.authorized
          ? 'Izin notifikasi diberikan.'
          : 'Izin notifikasi belum diberikan.';
    } catch (error) {
      _status = 'Izin notifikasi gagal diperiksa: $error';
    }
    if (!_disposed) notifyListeners();
  }

  void _receive(RemoteMessage message) {
    if (_disposed) return;
    final id = message.messageId;
    if (id != null && _notices.any((notice) => notice.id == id)) return;
    _notices.insert(
      0,
      KasKuNotice(
        id: id,
        title: message.notification?.title ?? 'Pemberitahuan KasKu',
        body: message.notification?.body ?? '',
        receivedAt: DateTime.now(),
      ),
    );
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _foreground?.cancel();
    _opened?.cancel();
    super.dispose();
  }
}

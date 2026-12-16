import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

class NotificationService {
  StreamSubscription<String>? _refreshSub;

  DatabaseReference _ref(String uid) =>
      FirebaseDatabase.instance.ref('fcmTokens/$uid');

  /// Demande la permission et enregistre le jeton de cet appareil.
  Future<void> register(String uid) async {
    debugPrint('[PUSH] register appelé pour $uid');
    try {
      final fm = FirebaseMessaging.instance;
      final perm = await fm.requestPermission();
      debugPrint('[PUSH] permission : ${perm.authorizationStatus}');
      final token = await fm.getToken();
      debugPrint('[PUSH] jeton : ${token == null ? "NULL" : "obtenu"}');
      if (token != null) {
        await _ref(uid).set(token);
        debugPrint('[PUSH] jeton écrit dans la base');
      }
      _refreshSub = fm.onTokenRefresh.listen((t) => _ref(uid).set(t));
    } catch (e) {
      debugPrint('[PUSH] ERREUR : $e');
    }
  }

  /// À appeler AVANT la déconnexion, pour ne plus recevoir les
  /// notifications de ce compte sur ce téléphone.
  Future<void> unregister(String uid) async {
    await _refreshSub?.cancel();
    try {
      await _ref(uid).remove().timeout(const Duration(seconds: 2));
      await FirebaseMessaging.instance.deleteToken();
    } catch (_) {}
  }
}

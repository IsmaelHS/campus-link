import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/widgets.dart';

class PresenceService with WidgetsBindingObserver {
  final FirebaseDatabase _db = FirebaseDatabase.instance;
  late DatabaseReference _me;
  StreamSubscription<DatabaseEvent>? _sub;

  void start(String uid) {
    _me = _db.ref('presence/$uid');
    WidgetsBinding.instance.addObserver(this);
    // .info/connected passe à true à chaque (re)connexion au serveur
    _sub = _db.ref('.info/connected').onValue.listen((e) {
      if (e.snapshot.value == true) _goOnline();
    });
  }

  Future<void> _goOnline() async {
    await _me.onDisconnect().set({
      'online': false,
      'lastSeen': ServerValue.timestamp,
    });
    await _me.set({'online': true, 'lastSeen': ServerValue.timestamp});
  }

  Future<void> _goOffline() =>
      _me.set({'online': false, 'lastSeen': ServerValue.timestamp});

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _goOnline();
    if (state == AppLifecycleState.paused) _goOffline();
  }

  Future<void> stop() async {
    WidgetsBinding.instance.removeObserver(this);
    await _sub?.cancel();
    try {
      await _goOffline().timeout(const Duration(seconds: 2));
    } catch (_) {}
  }

  /// uid -> en ligne ?
  static Stream<Map<String, bool>> all() {
    return FirebaseDatabase.instance
        .ref('presence')
        .onValue
        .map(
          (e) => {
            for (final c in e.snapshot.children)
              c.key!: ((c.value as Map)['online'] ?? false) == true,
          },
        );
  }
}

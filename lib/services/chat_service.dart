import 'package:firebase_database/firebase_database.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/message.dart';

class ChatService {
  final FirebaseDatabase _db;
  ChatService({FirebaseDatabase? db}) : _db = db ?? FirebaseDatabase.instance;

  Stream<List<Group>> groupsFor(AppUser u) {
    final Query q = u.role == UserRole.teacher
        ? _db.ref('groups')
        : _db.ref('groups').orderByChild('classe').equalTo(u.classe);
    return q.onValue.map((e) {
      final list = e.snapshot.children
          .map((c) => Group.fromMap(c.key!, c.value as Map))
          .toList();
      list.sort((a, b) => a.matiere.compareTo(b.matiere));
      return list;
    });
  }

  Future<void> createGroup(String classe, String matiere) {
    return _db.ref('groups').push().set({
      'classe': classe,
      'matiere': matiere.trim(),
      'createdAt': ServerValue.timestamp,
    });
  }

  Stream<List<Message>> messages(String groupId) {
    return _db
        .ref('messages/$groupId')
        .orderByChild('ts')
        .limitToLast(50)
        .onValue
        .map(
          (e) =>
              e.snapshot.children
                  .map((c) => Message.fromMap(c.key!, c.value as Map))
                  .toList()
                ..sort((a, b) => a.ts.compareTo(b.ts)),
        );
  }

  /// Hors ligne, le message est mis en file d'attente puis envoyé
  /// automatiquement au retour du réseau.
  Future<void> sendText(String groupId, AppUser u, String text) {
    return _db.ref('messages/$groupId').push().set({
      'senderId': u.uid,
      'senderName': u.name,
      'text': text,
      'ts': ServerValue.timestamp,
    });
  }

  Future<void> sendImage(String groupId, AppUser u, String base64Image) {
    return _db.ref('messages/$groupId').push().set({
      'senderId': u.uid,
      'senderName': u.name,
      'text': '',
      'image': base64Image,
      'ts': ServerValue.timestamp,
    });
  }
}

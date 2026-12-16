import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/app_user.dart';

import 'package:firebase_database/firebase_database.dart';

class AuthService {
  final FirebaseAuth _auth;
  final FirebaseFirestore _db;

  AuthService({FirebaseAuth? auth, FirebaseFirestore? db})
    : _auth = auth ?? FirebaseAuth.instance,
      _db = db ?? FirebaseFirestore.instance;

  Stream<User?> get authState => _auth.authStateChanges();

  /// Profil en temps réel (le rôle peut changer côté admin).
  Stream<AppUser?> profile(String uid) => _db
      .collection('users')
      .doc(uid)
      .snapshots()
      .map((s) => s.exists ? AppUser.fromMap(uid, s.data()!) : null);

  Future<void> register({
    required String name,
    required String email,
    required String password,
    required String classe,
  }) async {
    final cred = await _auth.createUserWithEmailAndPassword(
      email: email.trim(),
      password: password,
    );
    await _db
        .collection('users')
        .doc(cred.user!.uid)
        .set(
          AppUser(
            uid: cred.user!.uid,
            name: name.trim(),
            email: email.trim(),
            classe: classe,
            role: UserRole.student, // toujours étudiant à l'inscription
          ).toMap(),
        );
    await FirebaseDatabase.instance.ref('roles/${cred.user!.uid}').set({
      'role': 'student',
      'classe': classe,
    });
  }

  Future<void> login(String email, String password) =>
      _auth.signInWithEmailAndPassword(email: email.trim(), password: password);

  Future<void> logout() => _auth.signOut();

  /// Crée la copie du profil dans la Realtime Database si elle manque.
  /// Les règles n'autorisent que le rôle "student" ici.
  Future<void> ensureRoleMirror(AppUser u) async {
    try {
      final ref = FirebaseDatabase.instance.ref('roles/${u.uid}');
      final snap = await ref.get();
      if (!snap.exists) {
        await ref.set({'role': 'student', 'classe': u.classe});
      }
    } catch (_) {
      // hors ligne : on réessaiera à la prochaine ouverture
    }
  }

  /// Traduit les erreurs Firebase en messages lisibles.
  static String message(Object e) {
    if (e is FirebaseAuthException) {
      switch (e.code) {
        case 'email-already-in-use':
          return 'Cet e-mail est déjà utilisé.';
        case 'invalid-email':
          return 'Adresse e-mail invalide.';
        case 'weak-password':
          return 'Mot de passe trop faible (6 caractères minimum).';
        case 'invalid-credential':
        case 'wrong-password':
        case 'user-not-found':
          return 'E-mail ou mot de passe incorrect.';
        case 'network-request-failed':
          return 'Pas de connexion réseau. Réessayez.';
        case 'too-many-requests':
          return 'Trop de tentatives. Patientez un moment.';
      }
    }
    return 'Une erreur est survenue. Réessayez.';
  }
}

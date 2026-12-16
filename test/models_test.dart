import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campuslink/models/app_user.dart';
import 'package:campuslink/models/message.dart';
import 'package:campuslink/models/resource_doc.dart';
import 'package:campuslink/services/auth_service.dart';

void main() {
  group('Rôles', () {
    test('un rôle inconnu ou absent retombe sur student', () {
      expect(roleFromString('teacher'), UserRole.teacher);
      expect(roleFromString('delegate'), UserRole.delegate);
      expect(roleFromString('admin'), UserRole.student);
      expect(roleFromString(null), UserRole.student);
    });

    test('seuls délégués et enseignants gèrent les ressources', () {
      AppUser withRole(UserRole r) => AppUser(
        uid: 'u',
        name: 'N',
        email: 'e@x.com',
        classe: 'M2 OIGL',
        role: r,
      );

      expect(withRole(UserRole.student).canManageResources, isFalse);
      expect(withRole(UserRole.delegate).canManageResources, isTrue);
      expect(withRole(UserRole.teacher).canManageResources, isTrue);
    });

    test('AppUser : toMap puis fromMap redonne le même profil', () {
      const u = AppUser(
        uid: 'u1',
        name: 'Aïssa',
        email: 'a@x.com',
        classe: 'M1 OIGL',
        role: UserRole.delegate,
      );
      final back = AppUser.fromMap('u1', u.toMap());
      expect(back.name, u.name);
      expect(back.classe, u.classe);
      expect(back.role, UserRole.delegate);
    });
  });

  group('Messages et documents', () {
    test('Message.fromMap lit une image et tolère les champs absents', () {
      final m = Message.fromMap('m1', {
        'senderId': 'u1',
        'senderName': 'Aïssa',
        'text': '',
        'image': 'AAAA',
        'ts': 1765800000000,
      });
      expect(m.image, 'AAAA');
      expect(m.ts, 1765800000000);

      final vide = Message.fromMap('m2', {});
      expect(vide.text, '');
      expect(vide.image, isNull);
    });

    test('ResourceDoc.fromMap : type inconnu et libellés', () {
      final d = ResourceDoc.fromMap('d1', {
        'title': 'Algo S1',
        'type': 'corrige',
        'annee': 2025,
        'chunks': 2,
      });
      expect(d.type, DocType.corrige);
      expect(d.type.label, 'Corrigé');
      expect(docTypeFromString('nimporte'), DocType.cours);
    });
  });

  group('Erreurs d\'authentification', () {
    test('les codes Firebase sont traduits en messages lisibles', () {
      expect(
        AuthService.message(
          FirebaseAuthException(code: 'email-already-in-use'),
        ),
        'Cet e-mail est déjà utilisé.',
      );
      expect(
        AuthService.message(FirebaseAuthException(code: 'invalid-credential')),
        'E-mail ou mot de passe incorrect.',
      );
      expect(
        AuthService.message(
          FirebaseAuthException(code: 'network-request-failed'),
        ),
        'Pas de connexion réseau. Réessayez.',
      );
      expect(
        AuthService.message(Exception('autre')),
        'Une erreur est survenue. Réessayez.',
      );
    });
  });
}

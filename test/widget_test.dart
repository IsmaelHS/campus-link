import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campuslink/models/app_user.dart';

void main() {
  testWidgets('affiche le message de bienvenue et le rôle', (tester) async {
    const user = AppUser(
      uid: 'u1',
      name: 'Test Etudiant',
      email: 'test@example.com',
      classe: 'M2 OIGL',
      role: UserRole.student,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(body: Text('Bonjour ${user.name} (${user.role.name})')),
      ),
    );

    expect(find.text('Bonjour Test Etudiant (student)'), findsOneWidget);
  });
}

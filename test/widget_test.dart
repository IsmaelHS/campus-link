import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:campuslink/screens/login_screen.dart';
import 'package:flutter_svg/flutter_svg.dart';

void main() {
  testWidgets('LoginScreen refuse un formulaire vide', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));

    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('E-mail invalide'), findsNothing);

    await tester.tap(find.text('Se connecter'));
    await tester.pump();

    expect(find.text('E-mail invalide'), findsOneWidget);
    expect(find.text('Champ requis'), findsOneWidget);
  });

  testWidgets('LoginScreen propose de créer un compte', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: LoginScreen()));
    expect(find.text("Pas de compte ? S'inscrire"), findsOneWidget);
  });
}

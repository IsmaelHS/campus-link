import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import 'theme/app_theme.dart';
import 'firebase_options.dart';
import 'screens/auth_gate.dart';

import 'package:firebase_database/firebase_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  FirebaseDatabase.instance.setPersistenceEnabled(true);
  runApp(const CampusLinkApp());
}

class CampusLinkApp extends StatelessWidget {
  const CampusLinkApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CampusLink',
      theme: buildAppTheme(),
      home: const AuthGate(),
    );
  }
}

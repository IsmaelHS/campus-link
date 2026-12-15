import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../services/auth_service.dart';

class HomeScreen extends StatelessWidget {
  final AppUser user;
  const HomeScreen({super.key, required this.user});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('CampusLink'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => AuthService().logout(),
          ),
        ],
      ),
      body: Center(
        child: Text(
          'Bonjour ${user.name}\nClasse : ${user.classe}\nRôle : ${user.role.name}',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import '../services/notification_service.dart';
import 'resources_screen.dart';
import '../models/app_user.dart';
import '../services/auth_service.dart';
import '../services/presence_service.dart';
import 'groups_screen.dart';

class HomeScreen extends StatefulWidget {
  final AppUser user;
  const HomeScreen({super.key, required this.user});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _presence = PresenceService();
  final _push = NotificationService();
  int _tab = 0;

  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _presence.start(widget.user.uid);
    AuthService()
        .ensureRoleMirror(widget.user)
        .whenComplete(() => mounted ? setState(() => _ready = true) : null);
  }

  Future<void> _logout() async {
    await _presence.stop();
    await AuthService().logout();
    await _push.unregister(widget.user.uid);
  }

  // Convertit le rôle en libellé français.
  String _roleLabel() {
    switch (widget.user.role) {
      case UserRole.student:
        return 'Étudiant';
      case UserRole.delegate:
        return 'Délégué';
      case UserRole.teacher:
        return 'Enseignant';
    }
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final pages = [
      GroupsScreen(user: widget.user),
      ResourcesScreen(user: widget.user),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SvgPicture.asset('assets/images/icon_inverse.svg', height: 28),
            const SizedBox(width: 8),
            Text(_tab == 0 ? 'Messagerie' : 'Ressources'),
          ],
        ),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _roleLabel(),
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ),
          ),
          IconButton(icon: const Icon(Icons.logout), onPressed: _logout),
        ],
      ),
      body: pages[_tab],
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.chat), label: 'Messagerie'),
          NavigationDestination(icon: Icon(Icons.folder), label: 'Ressources'),
        ],
      ),
    );
  }
}

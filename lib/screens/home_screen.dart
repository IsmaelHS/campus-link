import 'package:flutter/material.dart';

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
    await _presence
        .stop(); // marqué hors ligne tant qu'on est encore authentifié
    await AuthService().logout();
    await _push.unregister(widget.user.uid);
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
        title: Text(_tab == 0 ? 'Messagerie' : 'Ressources'),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 4),
            child: Center(child: Text(widget.user.role.name)),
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

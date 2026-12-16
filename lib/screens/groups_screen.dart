import 'package:campuslink/theme/app_theme.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';
import 'register_screen.dart' show kClasses;

class GroupsScreen extends StatelessWidget {
  final AppUser user;
  const GroupsScreen({super.key, required this.user});

  Future<void> _create(BuildContext context) async {
    final classes = user.role == UserRole.teacher
        ? kClasses
        : <String>[user.classe];
    final res = await showDialog<(String, String)>(
      context: context,
      builder: (_) => _CreateGroupDialog(classes: classes),
    );
    if (res == null) return;
    try {
      await ChatService().createGroup(res.$1, res.$2);
    } catch (_) {
      if (context.mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Création impossible.')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<Group>>(
        stream: ChatService().groupsFor(user),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(
              child: Text('Impossible de charger les groupes.'),
            );
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }
          final groups = snap.data!;
          if (groups.isEmpty) {
            return Center(
              child: Text(
                user.canManageResources
                    ? 'Aucun groupe. Créez-en un avec le bouton +.'
                    : "Aucun groupe pour l'instant.",
              ),
            );
          }
          return ListView.separated(
            itemCount: groups.length,
            separatorBuilder: (_, _) => const Divider(height: 1),
            itemBuilder: (context, i) {
              final g = groups[i];
              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: AppColors.secondary.withValues(alpha: 0.4),
                  child: const Icon(Icons.groups, color: AppColors.primary),
                ),
                title: Text(g.matiere),
                subtitle: Text(g.classe),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ChatScreen(group: g, user: user),
                  ),
                ),
              );
            },
          );
        },
      ),
      floatingActionButton: user.canManageResources
          ? FloatingActionButton.extended(
              onPressed: () => _create(context),
              icon: const Icon(Icons.add),
              label: const Text('Groupe'),
            )
          : null,
    );
  }
}

class _CreateGroupDialog extends StatefulWidget {
  final List<String> classes;
  const _CreateGroupDialog({required this.classes});

  @override
  State<_CreateGroupDialog> createState() => _CreateGroupDialogState();
}

class _CreateGroupDialogState extends State<_CreateGroupDialog> {
  final _matiere = TextEditingController(text: 'Général');
  late String _classe = widget.classes.last;

  @override
  void dispose() {
    _matiere.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Nouveau groupe'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          DropdownButtonFormField<String>(
            initialValue: _classe,
            decoration: const InputDecoration(labelText: 'Classe'),
            items: widget.classes
                .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                .toList(),
            onChanged: (v) => setState(() => _classe = v!),
          ),
          TextField(
            controller: _matiere,
            decoration: const InputDecoration(labelText: 'Matière'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        FilledButton(
          onPressed: () {
            if (_matiere.text.trim().isEmpty) return;
            Navigator.pop(context, (_classe, _matiere.text.trim()));
          },
          child: const Text('Créer'),
        ),
      ],
    );
  }
}

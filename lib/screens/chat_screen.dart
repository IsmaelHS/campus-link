import 'dart:convert';
import 'dart:typed_data';

import '../theme/app_theme.dart';

import 'package:image_picker/image_picker.dart';

import '../services/image_service.dart';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/group.dart';
import '../models/message.dart';
import '../services/chat_service.dart';
import '../services/presence_service.dart';

class ChatScreen extends StatefulWidget {
  final Group group;
  final AppUser user;
  const ChatScreen({super.key, required this.group, required this.user});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chat = ChatService();
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _send() {
    final text = _input.text.trim();
    if (text.isEmpty) return;
    _input.clear();
    _chat.sendText(widget.group.id, widget.user, text).catchError((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Le message n'a pas pu être envoyé.")),
        );
      }
    });
  }

  Future<void> _attach() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (_) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Appareil photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Galerie'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    try {
      final b64 = await ImageService().pickBase64(source);
      if (b64 == null) return;
      await _chat.sendImage(widget.group.id, widget.user, b64);
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Impossible d'envoyer l'image.")),
        );
      }
    }
  }

  void _showMembers() {
    showModalBottomSheet(
      context: context,
      builder: (_) => _MembersSheet(classe: widget.group.classe),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.group.matiere, style: const TextStyle(fontSize: 18)),
            Text(widget.group.classe, style: const TextStyle(fontSize: 12)),
          ],
        ),
        actions: [
          IconButton(icon: const Icon(Icons.people), onPressed: _showMembers),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<List<Message>>(
              stream: _chat.messages(widget.group.id),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: Text('Messages indisponibles.'));
                }
                if (!snap.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final msgs = snap.data!.reversed.toList();
                if (msgs.isEmpty) {
                  return const Center(
                    child: Text('Aucun message. Lancez la discussion !'),
                  );
                }
                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.all(8),
                  itemCount: msgs.length,
                  itemBuilder: (_, i) => _Bubble(
                    msg: msgs[i],
                    mine: msgs[i].senderId == widget.user.uid,
                  ),
                );
              },
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.attach_file),
                    onPressed: _attach,
                  ),
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 4,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText: 'Votre message',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    onPressed: _send,
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatefulWidget {
  final Message msg;
  final bool mine;
  const _Bubble({required this.msg, required this.mine});

  @override
  State<_Bubble> createState() => _BubbleState();
}

class _BubbleState extends State<_Bubble> {
  Uint8List? _img;

  @override
  void initState() {
    super.initState();
    final b64 = widget.msg.image;
    if (b64 != null && b64.isNotEmpty) {
      try {
        _img = base64Decode(b64);
      } catch (_) {
        _img = null;
      }
    }
  }

  String _time() {
    final d = DateTime.fromMillisecondsSinceEpoch(widget.msg.ts);
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final msg = widget.msg;
    final mine = widget.mine;

    return Align(
      alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 3),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.75,
        ),
        decoration: BoxDecoration(
          color: mine ? AppColors.primary : Colors.white,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(14),
            topRight: const Radius.circular(14),
            bottomLeft: Radius.circular(mine ? 14 : 2),
            bottomRight: Radius.circular(mine ? 2 : 14),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (!mine)
              Text(
                msg.senderName,
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),

            if (_img != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: Image.memory(_img!, gaplessPlayback: true),
                ),
              ),

            if (msg.text.isNotEmpty)
              Text(
                msg.text,
                style: TextStyle(color: mine ? Colors.white : Colors.black87),
              ),

            Align(
              alignment: Alignment.centerRight,
              child: Text(
                _time(),
                style: TextStyle(
                  fontSize: 10,
                  color: mine ? Colors.white70 : Colors.grey,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MembersSheet extends StatelessWidget {
  final String classe;
  const _MembersSheet({required this.classe});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: FirebaseFirestore.instance
          .collection('users')
          .where('classe', isEqualTo: classe)
          .snapshots(),
      builder: (context, usersSnap) {
        if (!usersSnap.hasData) {
          return const SizedBox(
            height: 150,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        final docs = usersSnap.data!.docs;
        return StreamBuilder<Map<String, bool>>(
          stream: PresenceService.all(),
          builder: (context, presSnap) {
            final presence = presSnap.data ?? {};
            return ListView(
              shrinkWrap: true,
              children: [
                for (final d in docs)
                  ListTile(
                    leading: Icon(
                      Icons.circle,
                      size: 14,
                      color: presence[d.id] == true
                          ? Colors.green
                          : Colors.grey,
                    ),
                    title: Text(d.data()['name'] ?? ''),
                    subtitle: Text(
                      presence[d.id] == true ? 'En ligne' : 'Hors ligne',
                    ),
                  ),
              ],
            );
          },
        );
      },
    );
  }
}

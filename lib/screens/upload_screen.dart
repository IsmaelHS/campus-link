import 'dart:typed_data';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';

import '../models/app_user.dart';
import '../models/resource_doc.dart';
import '../services/resource_service.dart';

class UploadScreen extends StatefulWidget {
  final AppUser user;
  const UploadScreen({super.key, required this.user});

  @override
  State<UploadScreen> createState() => _UploadScreenState();
}

class _UploadScreenState extends State<UploadScreen> {
  final _form = GlobalKey<FormState>();
  final _title = TextEditingController();
  final _matiere = TextEditingController();
  String _filiere = kFilieres.first;
  int _annee = DateTime.now().year;
  DocType _type = DocType.cours;
  Uint8List? _bytes;
  String? _fileName;
  bool _loading = false;
  double _progress = 0;
  String? _error;

  @override
  void dispose() {
    _title.dispose();
    _matiere.dispose();
    super.dispose();
  }

  Future<void> _pick() async {
    final r = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf'],
    );
    if (r.isEmpty) return; // sélection annulée
    final f = r.first;
    if (f.path == null) {
      setState(() => _error = 'Lecture du fichier impossible.');
      return;
    }
    try {
      final bytes = await File(f.path!).readAsBytes();
      if (!mounted) return;
      if (bytes.length > ResourceService.maxBytes) {
        setState(() => _error = 'Fichier trop lourd (3 Mo maximum).');
        return;
      }
      setState(() {
        _bytes = bytes;
        _fileName = f.name;
        _error = null;
        if (_title.text.isEmpty) {
          _title.text = f.name.replaceAll(
            RegExp(r'\.pdf$', caseSensitive: false),
            '',
          );
        }
      });
    } catch (_) {
      if (mounted) setState(() => _error = 'Lecture du fichier impossible.');
    }
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_bytes == null) {
      setState(() => _error = 'Choisissez un fichier PDF.');
      return;
    }
    setState(() {
      _loading = true;
      _error = null;
      _progress = 0;
    });
    try {
      await ResourceService().upload(
        user: widget.user,
        title: _title.text,
        filiere: _filiere,
        matiere: _matiere.text,
        annee: _annee,
        type: _type,
        bytes: _bytes!,
        onProgress: (p) {
          if (mounted) setState(() => _progress = p);
        },
      );
      if (mounted) Navigator.pop(context, true);
    } catch (_) {
      if (mounted) {
        setState(
          () => _error =
              "Échec du dépôt. Vérifiez votre connexion et vos droits.",
        );
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final years = List.generate(9, (i) => DateTime.now().year - i);
    return Scaffold(
      appBar: AppBar(title: const Text('Déposer un document')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Form(
          key: _form,
          child: Column(
            children: [
              OutlinedButton.icon(
                onPressed: _loading ? null : _pick,
                icon: const Icon(Icons.picture_as_pdf),
                label: Text(_fileName ?? 'Choisir un PDF (3 Mo max)'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _title,
                decoration: const InputDecoration(
                  labelText: 'Titre',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<String>(
                initialValue: _filiere,
                decoration: const InputDecoration(
                  labelText: 'Filière',
                  border: OutlineInputBorder(),
                ),
                items: kFilieres
                    .map((f) => DropdownMenuItem(value: f, child: Text(f)))
                    .toList(),
                onChanged: (v) => setState(() => _filiere = v!),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _matiere,
                decoration: const InputDecoration(
                  labelText: 'Matière',
                  border: OutlineInputBorder(),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? 'Champ requis' : null,
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<int>(
                initialValue: _annee,
                decoration: const InputDecoration(
                  labelText: 'Année',
                  border: OutlineInputBorder(),
                ),
                items: years
                    .map((y) => DropdownMenuItem(value: y, child: Text('$y')))
                    .toList(),
                onChanged: (v) => setState(() => _annee = v!),
              ),
              const SizedBox(height: 12),
              DropdownButtonFormField<DocType>(
                initialValue: _type,
                decoration: const InputDecoration(
                  labelText: 'Type',
                  border: OutlineInputBorder(),
                ),
                items: DocType.values
                    .map(
                      (t) => DropdownMenuItem(value: t, child: Text(t.label)),
                    )
                    .toList(),
                onChanged: (v) => setState(() => _type = v!),
              ),
              if (_error != null) ...[
                const SizedBox(height: 12),
                Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ],
              if (_loading) ...[
                const SizedBox(height: 16),
                LinearProgressIndicator(value: _progress),
              ],
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _loading ? null : _submit,
                  child: const Text('Déposer'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

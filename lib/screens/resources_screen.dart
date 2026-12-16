import 'package:flutter/material.dart';
import 'package:open_filex/open_filex.dart';

import '../models/app_user.dart';
import '../models/resource_doc.dart';
import '../services/resource_service.dart';
import 'upload_screen.dart';

class ResourcesScreen extends StatefulWidget {
  final AppUser user;
  const ResourcesScreen({super.key, required this.user});

  @override
  State<ResourcesScreen> createState() => _ResourcesScreenState();
}

class _ResourcesScreenState extends State<ResourcesScreen> {
  final _res = ResourceService();
  late final FavoritesService _favService = FavoritesService(widget.user.uid);

  Set<String> _favs = {};
  Set<String> _local = {};
  final Set<String> _busy = {};

  String _query = '';
  String? _filiere;
  String? _matiere;
  int? _annee;
  DocType? _type;
  bool _onlyFav = false;
  bool _onlyLocal = false;

  @override
  void initState() {
    super.initState();
    _loadLocal();
  }

  Future<void> _loadLocal() async {
    final favs = await _favService.load();
    final local = await _res.downloadedIds();
    if (mounted) {
      setState(() {
        _favs = favs;
        _local = local;
      });
    }
  }

  void _toast(String msg) =>
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));

  Future<void> _toggleFav(ResourceDoc d) async {
    setState(() => _favs.contains(d.id) ? _favs.remove(d.id) : _favs.add(d.id));
    await _favService.save(_favs);
  }

  Future<void> _open(ResourceDoc d) async {
    if (_busy.contains(d.id)) return;
    setState(() => _busy.add(d.id));
    try {
      var file = await _res.localFile(d.id);
      if (!await file.exists()) file = await _res.download(d);
      if (mounted) setState(() => _local.add(d.id));
      final r = await OpenFilex.open(file.path);
      if (r.type != ResultType.done && mounted) {
        _toast('Aucune application PDF trouvée sur ce téléphone.');
      }
    } catch (_) {
      if (mounted) {
        _toast('Téléchargement impossible. Vérifiez votre connexion.');
      }
    } finally {
      if (mounted) setState(() => _busy.remove(d.id));
    }
  }

  Future<void> _delete(ResourceDoc d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Supprimer ce document ?'),
        content: Text(d.title),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await _res.delete(d);
      if (mounted) setState(() => _local.remove(d.id));
    } catch (_) {
      if (mounted) _toast('Suppression impossible.');
    }
  }

  Future<void> _upload() async {
    final done = await Navigator.push<bool>(
      context,
      MaterialPageRoute(builder: (_) => UploadScreen(user: widget.user)),
    );
    if (done == true && mounted) _toast('Document déposé.');
  }

  // Couleur du Chip selon le type de document.
  Color _typeColor(DocType type) {
    final label = type.label.toLowerCase();

    if (label.contains('cours')) {
      return Colors.blue;
    } else if (label.contains('sujet')) {
      return Colors.deepOrange;
    } else if (label.contains('corrig')) {
      return Colors.green;
    }

    return Theme.of(context).colorScheme.primary;
  }

  // Écran affiché lorsqu'aucun document ne correspond aux filtres.
  Widget _emptyDocuments() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.picture_as_pdf_outlined,
              size: 76,
              color: Colors.grey.shade400,
            ),
            const SizedBox(height: 16),
            const Text(
              'Aucun document',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Aucune ressource ne correspond à votre recherche.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey.shade600),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: StreamBuilder<List<ResourceDoc>>(
        stream: _res.stream(),
        builder: (context, snap) {
          if (snap.hasError) {
            return const Center(child: Text('Ressources indisponibles.'));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final all = snap.data!;
          final matieres = all.map((d) => d.matiere).toSet().toList()..sort();
          final annees = all.map((d) => d.annee).toSet().toList()
            ..sort((a, b) => b.compareTo(a));
          final q = _query.toLowerCase();

          final list = all.where((d) {
            return (_filiere == null || d.filiere == _filiere) &&
                (_matiere == null || d.matiere == _matiere) &&
                (_annee == null || d.annee == _annee) &&
                (_type == null || d.type == _type) &&
                (!_onlyFav || _favs.contains(d.id)) &&
                (!_onlyLocal || _local.contains(d.id)) &&
                (q.isEmpty ||
                    d.title.toLowerCase().contains(q) ||
                    d.matiere.toLowerCase().contains(q));
          }).toList();

          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: TextField(
                  decoration: const InputDecoration(
                    hintText: 'Rechercher un titre ou une matière',
                    prefixIcon: Icon(Icons.search),
                    border: OutlineInputBorder(),
                    isDense: true,
                  ),
                  onChanged: (v) => setState(() => _query = v),
                ),
              ),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Row(
                  children: [
                    _Filter<String>(
                      'Filière',
                      _filiere,
                      kFilieres,
                      (v) => setState(() => _filiere = v),
                      (v) => v,
                    ),
                    _Filter<String>(
                      'Matière',
                      _matiere,
                      matieres,
                      (v) => setState(() => _matiere = v),
                      (v) => v,
                    ),
                    _Filter<int>(
                      'Année',
                      _annee,
                      annees,
                      (v) => setState(() => _annee = v),
                      (v) => '$v',
                    ),
                    _Filter<DocType>(
                      'Type',
                      _type,
                      DocType.values,
                      (v) => setState(() => _type = v),
                      (v) => v.label,
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Favoris'),
                      selected: _onlyFav,
                      onSelected: (v) => setState(() => _onlyFav = v),
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: const Text('Téléchargés'),
                      selected: _onlyLocal,
                      onSelected: (v) => setState(() => _onlyLocal = v),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              Expanded(
                child: list.isEmpty
                    ? _emptyDocuments()
                    : ListView.builder(
                        itemCount: list.length,
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        itemBuilder: (context, i) => _tile(context, list[i]),
                      ),
              ),
            ],
          );
        },
      ),
      floatingActionButton: widget.user.canManageResources
          ? FloatingActionButton.extended(
              onPressed: _upload,
              icon: const Icon(Icons.upload_file),
              label: const Text('Déposer'),
            )
          : null,
    );
  }

  Widget _tile(BuildContext context, ResourceDoc d) {
    final fav = _favs.contains(d.id);
    final busy = _busy.contains(d.id);
    final local = _local.contains(d.id);
    final canDelete =
        widget.user.role == UserRole.teacher ||
        (widget.user.role == UserRole.delegate &&
            d.uploaderId == widget.user.uid);

    final typeColor = _typeColor(d.type);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: ListTile(
        leading: Icon(
          Icons.picture_as_pdf,
          color: Theme.of(context).colorScheme.primary,
          size: 30,
        ),
        title: Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${d.matiere} · ${d.annee}\n${d.filiere} · par ${d.uploaderName}',
            ),
            const SizedBox(height: 6),
            Chip(
              label: Text(
                d.type.label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
              backgroundColor: typeColor,
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
          ],
        ),
        isThreeLine: true,
        onTap: () => _open(d),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(
                fav ? Icons.star : Icons.star_border,
                color: fav ? Colors.amber : null,
              ),
              onPressed: () => _toggleFav(d),
            ),
            busy
                ? const Padding(
                    padding: EdgeInsets.all(12),
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : IconButton(
                    icon: Icon(local ? Icons.download_done : Icons.download),
                    onPressed: () => _open(d),
                  ),
            if (canDelete)
              IconButton(
                icon: const Icon(Icons.delete_outline),
                onPressed: () => _delete(d),
              ),
          ],
        ),
      ),
    );
  }
}

class _Filter<T> extends StatelessWidget {
  final String label;
  final T? value;
  final List<T> items;
  final ValueChanged<T?> onChanged;
  final String Function(T) text;

  const _Filter(this.label, this.value, this.items, this.onChanged, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: DropdownButton<T?>(
        value: items.contains(value) ? value : null,
        hint: Text(label),
        underline: const SizedBox.shrink(),
        items: [
          DropdownMenuItem<T?>(value: null, child: Text('$label : tous')),
          for (final i in items)
            DropdownMenuItem<T?>(value: i, child: Text(text(i))),
        ],
        onChanged: onChanged,
      ),
    );
  }
}

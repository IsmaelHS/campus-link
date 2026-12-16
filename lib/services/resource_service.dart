import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/app_user.dart';
import '../models/resource_doc.dart';

class ResourceService {
  static const maxBytes = 3 * 1024 * 1024;
  static const _chunkSize = 700000;

  final FirebaseFirestore _db;
  ResourceService({FirebaseFirestore? db})
    : _db = db ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('documents');

  Stream<List<ResourceDoc>> stream() => _col.snapshots().map((s) {
    final list = s.docs
        .map((d) => ResourceDoc.fromMap(d.id, d.data()))
        .toList();
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return list;
  });

  Future<void> upload({
    required AppUser user,
    required String title,
    required String filiere,
    required String matiere,
    required int annee,
    required DocType type,
    required Uint8List bytes,
    void Function(double)? onProgress,
  }) async {
    if (!user.canManageResources) throw StateError('Droits insuffisants');
    if (bytes.length > maxBytes) throw StateError('Fichier trop lourd');

    final b64 = base64Encode(bytes);
    final parts = <String>[
      for (var i = 0; i < b64.length; i += _chunkSize)
        b64.substring(i, min(i + _chunkSize, b64.length)),
    ];
    final ref = _col.doc();
    try {
      for (var i = 0; i < parts.length; i++) {
        await ref
            .collection('chunks')
            .doc(i.toString().padLeft(3, '0'))
            .set({'i': i, 'data': parts[i]})
            .timeout(const Duration(seconds: 30));
        onProgress?.call((i + 1) / (parts.length + 1));
      }
      // Le document n'est créé qu'à la fin : jamais de PDF incomplet visible.
      await ref
          .set({
            'title': title.trim(),
            'filiere': filiere,
            'matiere': matiere.trim(),
            'annee': annee,
            'type': type.name,
            'size': bytes.length,
            'chunks': parts.length,
            'uploaderId': user.uid,
            'uploaderName': user.name,
            'createdAt': FieldValue.serverTimestamp(),
          })
          .timeout(const Duration(seconds: 30));
      onProgress?.call(1);
    } catch (e) {
      await _deleteChunks(ref).catchError((_) {});
      rethrow;
    }
  }

  Future<void> _deleteChunks(
    DocumentReference<Map<String, dynamic>> ref,
  ) async {
    final snap = await ref.collection('chunks').get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  Future<void> delete(ResourceDoc d) async {
    final ref = _col.doc(d.id);
    await _deleteChunks(ref);
    await ref.delete();
    final f = await localFile(d.id);
    if (await f.exists()) await f.delete();
  }

  // ---------- Fichiers locaux (lecture hors ligne) ----------

  Future<Directory> _dir() async {
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/pdfs');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }

  Future<File> localFile(String id) async =>
      File('${(await _dir()).path}/$id.pdf');

  Future<Set<String>> downloadedIds() async {
    final files = (await _dir()).listSync();
    return {
      for (final f in files)
        if (f.path.endsWith('.pdf'))
          f.uri.pathSegments.last.replaceAll('.pdf', ''),
    };
  }

  /// Reconstitue le PDF depuis les morceaux (nécessite le réseau).
  Future<File> download(ResourceDoc d) async {
    final snap = await _col
        .doc(d.id)
        .collection('chunks')
        .orderBy('i')
        .get(const GetOptions(source: Source.server));
    if (snap.docs.length != d.chunks) {
      throw StateError('Document incomplet');
    }
    final b64 = snap.docs.map((c) => c.data()['data'] as String).join();
    final file = await localFile(d.id);
    await file.writeAsBytes(base64Decode(b64), flush: true);
    return file;
  }
}

/// Favoris stockés localement, par utilisateur.
class FavoritesService {
  final String uid;
  FavoritesService(this.uid);
  String get _key => 'fav_ids_$uid';

  Future<Set<String>> load() async {
    final p = await SharedPreferences.getInstance();
    return (p.getStringList(_key) ?? <String>[]).toSet();
  }

  Future<void> save(Set<String> ids) async {
    final p = await SharedPreferences.getInstance();
    await p.setStringList(_key, ids.toList());
  }
}

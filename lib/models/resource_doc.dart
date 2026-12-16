import 'package:cloud_firestore/cloud_firestore.dart';

const kFilieres = ['OIGL', 'Génie minier', 'Géologie', 'Génie industriel'];

enum DocType { cours, sujet, corrige }

extension DocTypeLabel on DocType {
  String get label => switch (this) {
    DocType.cours => 'Cours',
    DocType.sujet => 'Sujet',
    DocType.corrige => 'Corrigé',
  };
}

DocType docTypeFromString(String? v) =>
    DocType.values.firstWhere((t) => t.name == v, orElse: () => DocType.cours);

class ResourceDoc {
  final String id;
  final String title;
  final String filiere;
  final String matiere;
  final int annee;
  final DocType type;
  final int size;
  final int chunks;
  final String uploaderId;
  final String uploaderName;
  final int createdAt;

  const ResourceDoc({
    required this.id,
    required this.title,
    required this.filiere,
    required this.matiere,
    required this.annee,
    required this.type,
    required this.size,
    required this.chunks,
    required this.uploaderId,
    required this.uploaderName,
    required this.createdAt,
  });

  factory ResourceDoc.fromMap(String id, Map<String, dynamic> m) => ResourceDoc(
    id: id,
    title: m['title'] ?? '',
    filiere: m['filiere'] ?? '',
    matiere: m['matiere'] ?? '',
    annee: (m['annee'] ?? 0) as int,
    type: docTypeFromString(m['type'] as String?),
    size: (m['size'] ?? 0) as int,
    chunks: (m['chunks'] ?? 0) as int,
    uploaderId: m['uploaderId'] ?? '',
    uploaderName: m['uploaderName'] ?? '',
    // null tant que le serveur n'a pas confirmé l'écriture
    createdAt:
        (m['createdAt'] as Timestamp?)?.millisecondsSinceEpoch ??
        DateTime.now().millisecondsSinceEpoch,
  );
}

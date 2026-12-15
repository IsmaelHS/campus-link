class Group {
  final String id;
  final String classe;
  final String matiere;

  const Group({required this.id, required this.classe, required this.matiere});

  factory Group.fromMap(String id, Map m) => Group(
    id: id,
    classe: (m['classe'] ?? '') as String,
    matiere: (m['matiere'] ?? '') as String,
  );
}

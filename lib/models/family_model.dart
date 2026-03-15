class FamilyModel {
  final String id;
  final String name;
  final String kelompok;

  FamilyModel({
    required this.id,
    required this.name,
    required this.kelompok,
  });

  factory FamilyModel.fromFirestore(Map<String, dynamic> data, String documentId) {
    return FamilyModel(
      id: documentId,
      name: data['name'] ?? '',
      kelompok: data['kelompok'] ?? '',
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'name': name,
      'kelompok': kelompok,
    };
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

class Sensus {
  final String id;
  final String uuid;
  final String name;
  final String alias;
  final String gender;
  final String age;
  final String dateOfBirth;
  final String marriageStatus;
  final String level;
  final String kelompok;
  final String familyName;
  final String? familyId;
  final bool isActive;
  final bool isEducate;
  final bool isDuafa;
  final DateTime? createdAt;
  final int order;

  Sensus({
    required this.id,
    required this.uuid,
    required this.name,
    this.alias = '',
    this.gender = '',
    this.age = '',
    this.dateOfBirth = '',
    this.marriageStatus = '',
    this.level = '',
    this.kelompok = '',
    this.familyName = '',
    this.familyId,
    this.isActive = true,
    this.isEducate = false,
    this.isDuafa = false,
    this.createdAt,
    this.order = 0,
  });

  factory Sensus.fromFirestore(Map<String, dynamic> data, String documentId) {
    return Sensus(
      id: documentId,
      uuid: data['uuid'] ?? '',
      name: data['name'] ?? '',
      alias: data['alias'] ?? '',
      gender: data['gender'] ?? '',
      age: data['age']?.toString() ?? '',
      dateOfBirth: data['date_of_birth'] ?? '',
      marriageStatus: data['marriage_status'] ?? '',
      level: data['level'] ?? '',
      kelompok: data['kelompok'] ?? '',
      familyName: data['family_name'] ?? '',
      familyId: data['family_id']?.toString(),
      isActive: data['is_active'] ?? true,
      isEducate: data['is_educate'] ?? false,
      isDuafa: data['is_duafa'] ?? false,
      createdAt: data['created_at'] != null 
          ? (data['created_at'] is Timestamp 
              ? (data['created_at'] as Timestamp).toDate() 
              : DateTime.tryParse(data['created_at'].toString()))
          : null,
      order: (data['order'] is int) ? data['order'] : int.tryParse(data['order']?.toString() ?? '0') ?? 0,
    );
  }

  Map<String, dynamic> toFirestore() {
    return {
      'uuid': uuid,
      'name': name,
      'alias': alias,
      'gender': gender,
      'age': age,
      'date_of_birth': dateOfBirth,
      'marriage_status': marriageStatus,
      'level': level,
      'kelompok': kelompok,
      'family_name': familyName,
      'family_id': familyId,
      'is_active': isActive,
      'is_educate': isEducate,
      'is_duafa': isDuafa,
      'created_at': createdAt != null ? Timestamp.fromDate(createdAt!) : null,
      'order': order,
    };
  }
}
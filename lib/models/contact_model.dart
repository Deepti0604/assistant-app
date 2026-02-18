import 'package:cloud_firestore/cloud_firestore.dart';

/// Contact data model representing a contact person
class ContactModel {
  final String id;
  final String name;
  final String? email;
  final String? phone;
  final DateTime createdAt;

  const ContactModel({
    required this.id,
    required this.name,
    this.email,
    this.phone,
    required this.createdAt,
  });

  /// Create ContactModel from Firestore document
  factory ContactModel.fromJson(Map<String, dynamic> json, String docId) {
    return ContactModel(
      id: docId,
      name: json['name'] as String,
      email: json['email'] as String?,
      phone: json['phone'] as String?,
      createdAt: (json['createdAt'] as Timestamp).toDate(),
    );
  }

  /// Convert ContactModel to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'email': email,
      'phone': phone,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }

  /// Create a copy with optional field updates
  ContactModel copyWith({
    String? id,
    String? name,
    String? email,
    String? phone,
    DateTime? createdAt,
  }) {
    return ContactModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      createdAt: createdAt ?? this.createdAt,
    );
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Meeting record data model representing a completed meeting
class MeetingRecordModel {
  final String id;
  final String ownerId;
  final String title;
  final String contactPerson;
  final String? contactId;
  final DateTime meetingDate;
  final String? participants;
  final String? description;
  final String descriptionRaw;
  final List<String> keyPoints;
  final List<String> decisions;
  final List<String> followUp;
  final List<String> actionItems;
  final DateTime? followUpAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  const MeetingRecordModel({
    required this.id,
    required this.ownerId,
    required this.title,
    required this.contactPerson,
    this.contactId,
    required this.meetingDate,
    this.participants,
    this.description,
    required this.descriptionRaw,
    required this.keyPoints,
    required this.decisions,
    required this.followUp,
    required this.actionItems,
    this.followUpAt,
    required this.createdAt,
    required this.updatedAt,
  });

  /// Create MeetingRecordModel from Firestore document
  factory MeetingRecordModel.fromJson(Map<String, dynamic> json, String docId) {
    return MeetingRecordModel(
      id: docId,
      ownerId: json['owner_id'] as String,
      title: json['title'] as String,
      contactPerson: json['contact_person'] as String,
      contactId: json['contact_id'] as String?,
      meetingDate: (json['meeting_date'] as Timestamp).toDate(),
      participants: json['participants'] as String?,
      description: json['description'] as String?,
      descriptionRaw: json['description_raw'] as String? ?? json['description'] as String? ?? '',
      keyPoints: (json['key_points'] as List<dynamic>?)?.cast<String>() ?? [],
      decisions: (json['decisions'] as List<dynamic>?)?.cast<String>() ?? [],
      followUp: (json['follow_up'] as List<dynamic>?)?.cast<String>() ?? [],
      actionItems: (json['action_items'] as List<dynamic>?)?.cast<String>() ?? [],
      followUpAt: json['follow_up_at'] != null ? (json['follow_up_at'] as Timestamp).toDate() : null,
      createdAt: (json['created_at'] as Timestamp).toDate(),
      updatedAt: (json['updated_at'] as Timestamp).toDate(),
    );
  }

  /// Convert MeetingRecordModel to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'owner_id': ownerId,
      'title': title,
      'contact_person': contactPerson,
      if (contactId != null) 'contact_id': contactId,
      'meeting_date': Timestamp.fromDate(meetingDate),
      'participants': participants,
      'description': description,
      'description_raw': descriptionRaw,
      'key_points': keyPoints,
      'decisions': decisions,
      'follow_up': followUp,
      'action_items': actionItems,
      if (followUpAt != null) 'follow_up_at': Timestamp.fromDate(followUpAt!),
      'created_at': Timestamp.fromDate(createdAt),
      'updated_at': Timestamp.fromDate(updatedAt),
    };
  }

  /// Create a copy with optional field updates
  MeetingRecordModel copyWith({
    String? id,
    String? ownerId,
    String? title,
    String? contactPerson,
    String? contactId,
    DateTime? meetingDate,
    String? participants,
    String? description,
    String? descriptionRaw,
    List<String>? keyPoints,
    List<String>? decisions,
    List<String>? followUp,
    List<String>? actionItems,
    DateTime? followUpAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MeetingRecordModel(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      title: title ?? this.title,
      contactPerson: contactPerson ?? this.contactPerson,
      contactId: contactId ?? this.contactId,
      meetingDate: meetingDate ?? this.meetingDate,
      participants: participants ?? this.participants,
      description: description ?? this.description,
      descriptionRaw: descriptionRaw ?? this.descriptionRaw,
      keyPoints: keyPoints ?? this.keyPoints,
      decisions: decisions ?? this.decisions,
      followUp: followUp ?? this.followUp,
      actionItems: actionItems ?? this.actionItems,
      followUpAt: followUpAt ?? this.followUpAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// Format meeting date as display label (e.g., "23/04/24")
  String get dateLabel {
    final day = meetingDate.day.toString().padLeft(2, '0');
    final month = meetingDate.month.toString().padLeft(2, '0');
    final year = meetingDate.year.toString().substring(2);
    return '$day/$month/$year';
  }
}

import 'package:cloud_firestore/cloud_firestore.dart';

/// Reminder data model representing a reminder/task
class ReminderModel {
  final String id;
  final String title;
  final String contactPerson;
  final String? contactId;
  final DateTime scheduledAt;
  final DateTime createdAt;
  final String status;
  final int followUpCount;
  final Map<String, dynamic> notificationIds;

  const ReminderModel({
    required this.id,
    required this.title,
    required this.contactPerson,
    this.contactId,
    required this.scheduledAt,
    required this.createdAt,
    required this.status,
    required this.followUpCount,
    required this.notificationIds,
  });

  /// Create ReminderModel from Firestore document
  factory ReminderModel.fromJson(Map<String, dynamic> json, String docId) {
    return ReminderModel(
      id: docId,
      title: json['title'] as String,
      contactPerson: json['contactPerson'] as String,
      contactId: json['contactId'] as String?,
      scheduledAt: (json['scheduledAt'] as Timestamp).toDate(),
      createdAt: (json['createdAt'] as Timestamp).toDate(),
      status: json['status'] as String,
      followUpCount: json['followUpCount'] as int,
      notificationIds: Map<String, dynamic>.from(json['notificationIds'] as Map? ?? {}),
    );
  }

  /// Convert ReminderModel to JSON for Firestore
  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'contactPerson': contactPerson,
      if (contactId != null) 'contactId': contactId,
      'scheduledAt': Timestamp.fromDate(scheduledAt),
      'createdAt': Timestamp.fromDate(createdAt),
      'status': status,
      'followUpCount': followUpCount,
      'notificationIds': notificationIds,
    };
  }

  /// Create a copy with optional field updates
  ReminderModel copyWith({
    String? id,
    String? title,
    String? contactPerson,
    String? contactId,
    DateTime? scheduledAt,
    DateTime? createdAt,
    String? status,
    int? followUpCount,
    Map<String, dynamic>? notificationIds,
  }) {
    return ReminderModel(
      id: id ?? this.id,
      title: title ?? this.title,
      contactPerson: contactPerson ?? this.contactPerson,
      contactId: contactId ?? this.contactId,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      createdAt: createdAt ?? this.createdAt,
      status: status ?? this.status,
      followUpCount: followUpCount ?? this.followUpCount,
      notificationIds: notificationIds ?? this.notificationIds,
    );
  }

  /// Format scheduled date as display label (e.g., "Today, 3:00 PM")
  String get whenLabel {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final scheduledDay = DateTime(scheduledAt.year, scheduledAt.month, scheduledAt.day);
    
    final hour = scheduledAt.hour;
    final minute = scheduledAt.minute.toString().padLeft(2, '0');
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour > 12 ? hour - 12 : (hour == 0 ? 12 : hour);
    
    if (scheduledDay == today) {
      return 'Today, $displayHour:$minute $period';
    } else if (scheduledDay == today.add(const Duration(days: 1))) {
      return 'Tomorrow, $displayHour:$minute $period';
    } else {
      final day = scheduledAt.day.toString().padLeft(2, '0');
      final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
      final month = monthNames[scheduledAt.month - 1];
      return '$day $month, $displayHour:$minute $period';
    }
  }
}

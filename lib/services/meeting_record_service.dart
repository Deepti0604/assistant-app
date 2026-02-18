import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:nukleusassistantapp/models/meeting_record_model.dart';

/// Service class for managing meeting records in Firestore
class MeetingRecordService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get all meeting records for current user, ordered by meeting date (newest first)
  Future<List<MeetingRecordModel>> getMeetingRecords() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .orderBy('meeting_date', descending: true)
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) => MeetingRecordModel.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error getting meeting records: $e');
      return [];
    }
  }

  /// Stream meeting records for current user
  Stream<List<MeetingRecordModel>> watchMeetingRecords() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return Stream.value([]);

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('meetings')
        .orderBy('meeting_date', descending: true)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => MeetingRecordModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  /// Create a new meeting record
  Future<String> createMeetingRecord({
    required String title,
    required String contactPerson,
    String? contactId,
    required DateTime meetingDate,
    String? participants,
    String? description,
    required String descriptionRaw,
    List<String>? keyPoints,
    List<String>? decisions,
    List<String>? followUp,
    List<String>? actionItems,
    DateTime? followUpAt,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      final now = DateTime.now();
      final recordData = {
        'owner_id': currentUser.uid,
        'title': title,
        'contact_person': contactPerson,
        if (contactId != null) 'contact_id': contactId,
        'meeting_date': Timestamp.fromDate(meetingDate),
        'participants': participants ?? '',
        'description': description,
        'description_raw': descriptionRaw,
        'key_points': keyPoints ?? [],
        'decisions': decisions ?? [],
        'follow_up': followUp ?? [],
        'action_items': actionItems ?? [],
        if (followUpAt != null) 'follow_up_at': Timestamp.fromDate(followUpAt),
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      };

      final docRef = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .add(recordData);
      return docRef.id;
    } catch (e) {
      debugPrint('Error creating meeting record: $e');
      rethrow;
    }
  }

  /// Update an existing meeting record
  Future<void> updateMeetingRecord({
    required String recordId,
    String? title,
    String? contactPerson,
    DateTime? meetingDate,
    String? participants,
    String? description,
    String? descriptionRaw,
    List<String>? keyPoints,
    List<String>? decisions,
    List<String>? followUp,
    List<String>? actionItems,
    DateTime? followUpAt,
    bool? clearFollowUpAt,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      final updates = <String, dynamic>{
        'updated_at': Timestamp.fromDate(DateTime.now()),
        if (title != null) 'title': title,
        if (contactPerson != null) 'contact_person': contactPerson,
        if (meetingDate != null) 'meeting_date': Timestamp.fromDate(meetingDate),
        if (participants != null) 'participants': participants,
        if (description != null) 'description': description,
        if (descriptionRaw != null) 'description_raw': descriptionRaw,
        if (keyPoints != null) 'key_points': keyPoints,
        if (decisions != null) 'decisions': decisions,
        if (followUp != null) 'follow_up': followUp,
        if (actionItems != null) 'action_items': actionItems,
        if (followUpAt != null) 'follow_up_at': Timestamp.fromDate(followUpAt),
        if (clearFollowUpAt == true) 'follow_up_at': FieldValue.delete(),
      };

      await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .doc(recordId)
          .update(updates);
    } catch (e) {
      debugPrint('Error updating meeting record: $e');
      rethrow;
    }
  }

  /// Delete a meeting record
  Future<void> deleteMeetingRecord(String recordId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .doc(recordId)
          .delete();
    } catch (e) {
      debugPrint('Error deleting meeting record: $e');
      rethrow;
    }
  }

  /// Get meeting record by ID
  Future<MeetingRecordModel?> getMeetingRecordById(String recordId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .doc(recordId)
          .get();
      if (!doc.exists) return null;

      return MeetingRecordModel.fromJson(doc.data()!, doc.id);
    } catch (e) {
      debugPrint('Error getting meeting record by ID: $e');
      return null;
    }
  }

  /// Get unique contact persons from all meetings
  Future<List<String>> getContactPersons() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('meetings')
          .get();

      final contacts = <String>{};
      for (final doc in snapshot.docs) {
        final contact = doc.data()['contact_person'] as String?;
        if (contact != null && contact.isNotEmpty) {
          contacts.add(contact);
        }
      }
      return contacts.toList()..sort();
    } catch (e) {
      debugPrint('Error getting contact persons: $e');
      return [];
    }
  }
}

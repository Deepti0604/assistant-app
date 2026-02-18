import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

class TaskService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Stream all tasks for a contact (live updates)
  Stream<QuerySnapshot<Map<String, dynamic>>> streamTasksForContact({
    required String contactId,
  }) {
    final user = _auth.currentUser;
    if (user == null) {
      return const Stream.empty();
    }

    return _firestore
        .collection('users')
        .doc(user.uid)
        .collection('contacts')
        .doc(contactId)
        .collection('tasks')
        .orderBy('updated_at', descending: true)
        .snapshots();
  }

  // Update status of a specific task
  Future<void> updateTaskStatus({
    required String contactId,
    required String taskId,
    required String newStatus, // ASSIGNED | IN_PROGRESS | COMPLETED
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('contacts')
          .doc(contactId)
          .collection('tasks')
          .doc(taskId)
          .update({
        'status': newStatus,
        'updated_at': Timestamp.fromDate(DateTime.now()),
      });
    } catch (e) {
      debugPrint('Error updating task status: $e');
      rethrow;
    }
  }

  // Create new task under contact
  Future<String> createTaskForContact({
    required String contactId,
    required String contactName,
    required String title,
    required String status,
    String? notes,
    DateTime? dueAt,
  }) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not authenticated');

      final now = DateTime.now();

      // ✅ 1) owner name for email body
      final ownerName = (user.displayName ?? user.email ?? 'User').toString().trim();

      // ✅ 2) fetch contact email (recommended)
      String? contactEmail;
      try {
        final contactSnap = await _firestore
            .collection('users')
            .doc(user.uid)
            .collection('contacts')
            .doc(contactId)
            .get();

        if (contactSnap.exists) {
          final data = contactSnap.data();
          final e = (data?['email'] ?? '').toString().trim();
          if (e.isNotEmpty) contactEmail = e;
        }
      } catch (e) {
        // Not fatal: still create task even if email not found
        debugPrint('Warning: failed to load contact email: $e');
      }

      final data = <String, dynamic>{
        'owner_id': user.uid,
        'owner_name': ownerName, // ✅ added
        'contact_id': contactId,
        'contact_name': contactName,
        if (contactEmail != null) 'contact_email': contactEmail, // ✅ added
        'title': title,
        'status': status,
        'notes': notes,
        if (dueAt != null) 'due_at': Timestamp.fromDate(dueAt),
        'created_at': Timestamp.fromDate(now),
        'updated_at': Timestamp.fromDate(now),
      };

      final docRef = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('contacts')
          .doc(contactId)
          .collection('tasks')
          .add(data);

      return docRef.id;
    } catch (e) {
      debugPrint('Error creating task: $e');
      rethrow;
    }
  }
}
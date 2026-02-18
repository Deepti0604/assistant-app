import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:nukleusassistantapp/models/reminder_model.dart';
import 'package:nukleusassistantapp/services/notification_service.dart';

/// Service class for managing reminders in Firestore
class ReminderService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get all reminders for current user, ordered by scheduled date
  Future<List<ReminderModel>> getReminders() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('reminders')
          .orderBy('scheduledAt', descending: false)
          .limit(100)
          .get();

      return snapshot.docs
          .map((doc) => ReminderModel.fromJson(doc.data(), doc.id))
          .toList();
    } catch (e) {
      debugPrint('Error getting reminders: $e');
      return [];
    }
  }

  /// Stream reminders for current user
  Stream<List<ReminderModel>> watchReminders() {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return Stream.value([]);

    return _firestore
        .collection('users')
        .doc(currentUser.uid)
        .collection('reminders')
        .orderBy('scheduledAt', descending: false)
        .limit(100)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ReminderModel.fromJson(doc.data(), doc.id))
            .toList());
  }

  /// Create a new reminder
  Future<String> createReminder({
    required String title,
    required String contactPerson,
    String? contactId,
    required DateTime scheduledAt,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      final reminderData = {
        'title': title,
        'contactPerson': contactPerson,
        if (contactId != null) 'contactId': contactId,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'createdAt': FieldValue.serverTimestamp(),
        'status': 'PENDING',
        'followUpCount': 0,
        'notificationIds': {},
      };

      final docRef = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('reminders')
          .add(reminderData);

      // Schedule notifications + persist notification IDs.
      try {
        final reminder = ReminderModel(
          id: docRef.id,
          title: title,
          contactPerson: contactPerson,
          contactId: contactId,
          scheduledAt: scheduledAt,
          createdAt: DateTime.now(),
          status: 'PENDING',
          followUpCount: 0,
          notificationIds: const {},
        );
        final ids = await NotificationService.instance.scheduleReminderNotifications(reminder);
        await docRef.update({'notificationIds': ids});
      } catch (e) {
        debugPrint('Failed to schedule notifications for reminder ${docRef.id}: $e');
      }

      return docRef.id;
    } catch (e) {
      debugPrint('Error creating reminder: $e');
      rethrow;
    }
  }

  /// Update an existing reminder
  Future<void> updateReminder({
    required String reminderId,
    String? title,
    String? contactPerson,
    DateTime? scheduledAt,
  }) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      // Fetch existing reminder so we can cancel old scheduled notifications.
      final existing = await getReminderById(reminderId);
      if (existing != null && existing.notificationIds.isNotEmpty) {
        await NotificationService.instance.cancelReminderNotifications(existing.notificationIds);
      }

      final updates = <String, dynamic>{
        if (title != null) 'title': title,
        if (contactPerson != null) 'contactPerson': contactPerson,
        if (scheduledAt != null) 'scheduledAt': Timestamp.fromDate(scheduledAt),
      };

      final docRef = _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('reminders')
          .doc(reminderId);

      await docRef.update(updates);

      // Reschedule notifications using the updated values and persist new IDs.
      try {
        if (existing == null) return;

        final updatedReminder = existing.copyWith(
          title: title ?? existing.title,
          contactPerson: contactPerson ?? existing.contactPerson,
          scheduledAt: scheduledAt ?? existing.scheduledAt,
        );

        final ids = await NotificationService.instance.scheduleReminderNotifications(updatedReminder);
        await docRef.update({'notificationIds': ids});
      } catch (e) {
        debugPrint('Failed to reschedule notifications for reminder $reminderId: $e');
      }
    } catch (e) {
      debugPrint('Error updating reminder: $e');
      rethrow;
    }
  }

  /// Delete a reminder
  Future<void> deleteReminder(String reminderId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) throw Exception('User not authenticated');

      // Cancel scheduled notifications (best-effort).
      try {
        final existing = await getReminderById(reminderId);
        if (existing != null && existing.notificationIds.isNotEmpty) {
          await NotificationService.instance.cancelReminderNotifications(existing.notificationIds);
        }
      } catch (e) {
        debugPrint('Failed to cancel notifications for reminder $reminderId: $e');
      }

      await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('reminders')
          .doc(reminderId)
          .delete();
    } catch (e) {
      debugPrint('Error deleting reminder: $e');
      rethrow;
    }
  }

  /// Get reminder by ID
  Future<ReminderModel?> getReminderById(String reminderId) async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return null;

      final doc = await _firestore
          .collection('users')
          .doc(currentUser.uid)
          .collection('reminders')
          .doc(reminderId)
          .get();
      if (!doc.exists) return null;

      return ReminderModel.fromJson(doc.data()!, doc.id);
    } catch (e) {
      debugPrint('Error getting reminder by ID: $e');
      return null;
    }
  }
}

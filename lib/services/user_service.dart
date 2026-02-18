import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'package:nukleusassistantapp/models/user_model.dart';

/// Service class for managing user data in Firestore
class UserService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  /// Get current user's data
  Future<UserModel?> getCurrentUser() async {
    try {
      final currentUser = _auth.currentUser;
      if (currentUser == null) return null;

      final doc = await _firestore.collection('users').doc(currentUser.uid).get();
      if (!doc.exists) return null;

      return UserModel.fromJson(doc.data()!);
    } catch (e) {
      debugPrint('Error getting current user: $e');
      return null;
    }
  }

  /// Get user by ID
  Future<UserModel?> getUserById(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (!doc.exists) return null;

      return UserModel.fromJson(doc.data()!);
    } catch (e) {
      debugPrint('Error getting user by ID: $e');
      return null;
    }
  }

  /// Create or update user profile
  Future<void> createOrUpdateUser({
    required String uid,
    required String name,
    required String email,
  }) async {
    try {
      final now = DateTime.now();
      final userRef = _firestore.collection('users').doc(uid);
      final doc = await userRef.get();

      final userData = {
        'uid': uid,
        'name': name,
        'email': email,
        'updated_at': Timestamp.fromDate(now),
        if (!doc.exists) 'created_at': Timestamp.fromDate(now),
      };

      await userRef.set(userData, SetOptions(merge: true));
    } catch (e) {
      debugPrint('Error creating/updating user: $e');
      rethrow;
    }
  }

  /// Update user profile
  Future<void> updateUserProfile({
    required String uid,
    String? name,
  }) async {
    try {
      final updates = <String, dynamic>{
        'updated_at': Timestamp.fromDate(DateTime.now()),
        if (name != null) 'name': name,
      };

      await _firestore.collection('users').doc(uid).update(updates);
    } catch (e) {
      debugPrint('Error updating user profile: $e');
      rethrow;
    }
  }

  /// Stream user data changes
  Stream<UserModel?> watchUser(String uid) {
    return _firestore
        .collection('users')
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromJson(doc.data()!) : null);
  }
}

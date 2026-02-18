import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:nukleusassistantapp/models/contact_model.dart';

class ContactService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  /// Get current user's contacts collection reference
  CollectionReference? get _contactsCollection {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;
    return _firestore.collection('users').doc(uid).collection('contacts');
  }

  /// Stream all contacts for current user ordered by name
  Stream<List<ContactModel>> streamContacts() {
    final collection = _contactsCollection;
    if (collection == null) return Stream.value([]);

    return collection.orderBy('name').snapshots()
        .handleError((e) => debugPrint('contacts snapshots error: $e'))
        .map((snapshot) =>
            snapshot.docs.map((doc) => ContactModel.fromJson(doc.data() as Map<String, dynamic>, doc.id)).toList());
  }

  /// Create a new contact
  Future<ContactModel> createContact({
    required String name,
    String? email,
    String? phone,
  }) async {
    final collection = _contactsCollection;
    if (collection == null) {
      throw Exception('User not authenticated');
    }

    final newContact = ContactModel(
      id: '', // Will be replaced with actual ID
      name: name,
      email: email,
      phone: phone,
      createdAt: DateTime.now(),
    );

    final docRef = await collection.add(newContact.toJson());
    return newContact.copyWith(id: docRef.id);
  }

  /// Get single contact by ID
  Future<ContactModel?> getContact(String contactId) async {
    final collection = _contactsCollection;
    if (collection == null) return null;

    final doc = await collection.doc(contactId).get();
    if (!doc.exists) return null;
    return ContactModel.fromJson(doc.data() as Map<String, dynamic>, doc.id);
  }

  /// Update existing contact
  Future<void> updateContact(String contactId, {String? name, String? email, String? phone}) async {
    final collection = _contactsCollection;
    if (collection == null) {
      throw Exception('User not authenticated');
    }

    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (email != null) updates['email'] = email;
    if (phone != null) updates['phone'] = phone;

    if (updates.isNotEmpty) {
      await collection.doc(contactId).update(updates);
    }
  }

  /// Delete contact
  Future<void> deleteContact(String contactId) async {
    final collection = _contactsCollection;
    if (collection == null) {
      throw Exception('User not authenticated');
    }

    await collection.doc(contactId).delete();
  }
}

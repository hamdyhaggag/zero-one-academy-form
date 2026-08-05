// lib/firebase_service.dart
// Firebase Core & Cloud Firestore — Zero One Academy

import 'package:flutter/foundation.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

class FirebaseService {
  static bool _initialized = false;

  /// Initialize Firebase using the auto-generated options
  static Future<void> init() async {
    if (_initialized) return;
    try {
      if (Firebase.apps.isEmpty) {
        await Firebase.initializeApp(
          options: DefaultFirebaseOptions.currentPlatform,
        );
      }
      _initialized = true;
    } catch (e) {
      debugPrint('Firebase init error: $e');
    }
  }

  static FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Save a student registration to Firestore collection 'registrations'
  static Future<void> saveRegistration(Map<String, dynamic> data) async {
    if (!_initialized) return;
    try {
      await _db.collection('registrations').add(data);
    } catch (e) {
      debugPrint('Firestore save error: $e');
    }
  }

  /// Real-time stream of all registrations (newest first)
  static Stream<List<Map<String, dynamic>>> registrationsStream() {
    return _db
        .collection('registrations')
        .orderBy('submittedAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((doc) {
              final data = Map<String, dynamic>.from(doc.data());
              data['_id'] = doc.id;
              return data;
            }).toList());
  }

  /// Fetch all registrations once (for initial load / CSV export)
  static Future<List<Map<String, dynamic>>> fetchAll() async {
    if (!_initialized) return [];
    try {
      final snap = await _db
          .collection('registrations')
          .orderBy('submittedAt', descending: true)
          .get();
      return snap.docs.map((doc) {
        final data = Map<String, dynamic>.from(doc.data());
        data['_id'] = doc.id;
        return data;
      }).toList();
    } catch (e) {
      debugPrint('Firestore fetch error: $e');
      return [];
    }
  }

  /// Clear all registrations (batch delete)
  static Future<void> clearAll() async {
    try {
      final snap = await _db.collection('registrations').get();
      final batch = _db.batch();
      for (final doc in snap.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    } catch (e) {
      debugPrint('Firestore clear error: $e');
    }
  }
}

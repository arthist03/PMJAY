import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import '../utils/app_logger.dart';

/// Lightweight service to record anonymous smart search cases
class MemoryService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static CollectionReference get _memory => _firestore.collection('anonymous_case_memory');

  /// Saves an anonymous completed or abandoned case record to Firestore.
  static void saveAnonymousCase({
    required String searchQuery,
    required List<String> selectedPackages,
    required bool completedProcess,
    String? patientType,
  }) {
    // Removed the empty query check so it saves checklist events properly even if created manually.
    final doc = <String, dynamic>{
      'searchQuery': searchQuery,
      'selectedPackages': selectedPackages,
      'completedProcess': completedProcess,
      'timestamp': FieldValue.serverTimestamp(),
      if (patientType != null) 'patientType': patientType,
    };

    _memory.add(doc).catchError((e) {
      AppLogger.log('⚡ MemoryService write failed: $e');
    });
  }
}

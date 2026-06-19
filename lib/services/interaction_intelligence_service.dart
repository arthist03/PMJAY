import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/interaction_signal.dart';
import '../utils/app_logger.dart';

/// Fire-and-forget service for recording user interaction signals.
///
/// Writes anonymous behavioral data to Firestore `interaction_signals` collection.
/// No patient data is ever stored — only package codes, query terms, and action types.
///
/// This data powers the AI learning loop:
///   User acts → Signal recorded → Aggregated → Fed back into search/AI prompts
class InteractionIntelligenceService {
  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static final FirebaseAuth _auth = FirebaseAuth.instance;

  static CollectionReference get _signals =>
      _firestore.collection('interaction_signals');

  // ──────────────────────────────────────────────
  //  Privacy: One-way hash the UID
  // ──────────────────────────────────────────────

  static String _hashUid(String uid) {
    // Simple one-way hash using Dart's built-in hashCode
    // Combined with a salt prefix for extra obfuscation
    final salted = 'maa_signal_$uid';
    final hash1 = salted.hashCode.toRadixString(16);
    final hash2 = salted.split('').reversed.join().hashCode.toRadixString(16);
    final combined = '${hash1}${hash2}';
    return combined.length > 16 ? combined.substring(0, 16) : combined;
  }

  // ──────────────────────────────────────────────
  //  Core write – fire-and-forget
  // ──────────────────────────────────────────────

  static void recordSignal(InteractionSignal signal) {
    final user = _auth.currentUser;
    if (user == null) return;

    // Skip empty signals
    if (signal.searchQuery.isEmpty &&
        signal.aiSuggestedCodes.isEmpty &&
        signal.userSelectedCodes.isEmpty) {
      return;
    }

    final doc = <String, dynamic>{
      ...signal.toMap(),
      'hashedUid': _hashUid(user.uid),
      'timestamp': FieldValue.serverTimestamp(),
    };

    _signals.add(doc).then((_) {}, onError: (e) {
      AppLogger.log('⚡ InteractionIntelligence write failed: $e');
    });

    AppLogger.log(
        '🧠 Signal recorded: ${signal.signalType} [${signal.featureSource}]');
  }

  // ──────────────────────────────────────────────
  //  Convenience: Smart Search signals
  // ──────────────────────────────────────────────

  /// Record when Smart Search returns AI results.
  static void recordSmartSearchSuggestion({
    required String query,
    required List<String> suggestedCodes,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'ai_suggested',
      featureSource: 'smart_search',
      searchQuery: query,
      aiSuggestedCodes: suggestedCodes,
    ));
  }

  /// Record when a user selects a specific package from search results.
  static void recordSmartSearchSelection({
    required String query,
    required String selectedCode,
    required List<String> allSuggestedCodes,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_selected',
      featureSource: 'smart_search',
      searchQuery: query,
      aiSuggestedCodes: allSuggestedCodes,
      userSelectedCodes: [selectedCode],
    ));
  }

  // ──────────────────────────────────────────────
  //  Convenience: Interactive SSP signals
  // ──────────────────────────────────────────────

  /// Record when Interactive SSP flow starts with AI suggestions.
  static void recordSSPStart({
    required String query,
    required List<String> parsedTerms,
    required bool isPro,
    String? patientType,
    String? scheme,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'ai_suggested',
      featureSource: isPro ? 'pro_ssp' : 'interactive_ssp',
      searchQuery: query,
      patientType: patientType,
      scheme: scheme,
      metadata: {
        'parsedTerms': parsedTerms,
      },
    ));
  }

  /// Record when user selects an option in an SSP step.
  static void recordSSPStepSelection({
    required String query,
    required int stepNumber,
    required String stepName,
    required String selectedOptionId,
    required String selectedOptionLabel,
    required List<String> allOptionIds,
    required bool isPro,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_selected',
      featureSource: isPro ? 'pro_ssp' : 'interactive_ssp',
      searchQuery: query,
      userSelectedCodes: [selectedOptionId],
      metadata: {
        'stepNumber': stepNumber,
        'stepName': stepName,
        'selectedLabel': selectedOptionLabel,
        'totalOptions': allOptionIds.length,
      },
    ));
  }

  /// Record when SSP flow completes with final recommendation.
  static void recordSSPComplete({
    required String query,
    required List<String> aiSuggestedCodes,
    required List<String> finalSelectedCodes,
    required bool isPro,
    String? patientType,
    String? scheme,
  }) {
    // Calculate what user added vs removed
    final aiSet = aiSuggestedCodes.toSet();
    final finalSet = finalSelectedCodes.toSet();
    final added = finalSet.difference(aiSet).toList();
    final removed = aiSet.difference(finalSet).toList();

    recordSignal(InteractionSignal(
      signalType: 'session_complete',
      featureSource: isPro ? 'pro_ssp' : 'interactive_ssp',
      searchQuery: query,
      aiSuggestedCodes: aiSuggestedCodes,
      userSelectedCodes: finalSelectedCodes,
      userAddedCodes: added,
      userRemovedCodes: removed,
      patientType: patientType,
      scheme: scheme,
      metadata: {
        'aiAccuracy':
            aiSet.isEmpty ? 0.0 : aiSet.intersection(finalSet).length / aiSet.length,
      },
    ));
  }

  /// Record when SSP flow is abandoned.
  static void recordSSPAbandon({
    required String query,
    required int lastStep,
    required String? lastStepName,
    required bool isPro,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'session_abandoned',
      featureSource: isPro ? 'pro_ssp' : 'interactive_ssp',
      searchQuery: query,
      metadata: {
        'lastStep': lastStep,
        if (lastStepName != null) 'lastStepName': lastStepName,
      },
    ));
  }

  // ──────────────────────────────────────────────
  //  Convenience: Manual package actions
  // ──────────────────────────────────────────────

  /// Record when user manually adds a package (not AI-suggested).
  static void recordManualAdd({
    required String query,
    required String addedCode,
    required String featureSource,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_added',
      featureSource: featureSource,
      searchQuery: query,
      userAddedCodes: [addedCode],
    ));
  }

  /// Record when user removes a package.
  static void recordManualRemove({
    required String query,
    required String removedCode,
    required String featureSource,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_removed',
      featureSource: featureSource,
      searchQuery: query,
      userRemovedCodes: [removedCode],
    ));
  }

  // ──────────────────────────────────────────────
  //  Convenience: Cart signals
  // ──────────────────────────────────────────────

  /// Record when a package is added to cart.
  static void recordCartAdd({
    required String packageCode,
    String? searchQuery,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_selected',
      featureSource: 'manual_cart',
      searchQuery: searchQuery ?? '',
      userSelectedCodes: [packageCode],
    ));
  }

  /// Record when a package is removed from cart.
  static void recordCartRemove({
    required String packageCode,
    String? searchQuery,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'user_removed',
      featureSource: 'manual_cart',
      searchQuery: searchQuery ?? '',
      userRemovedCodes: [packageCode],
    ));
  }

  // ──────────────────────────────────────────────
  //  Convenience: Checklist / Session completion
  // ──────────────────────────────────────────────

  /// Record when a full session is completed (checklist marked done).
  static void recordChecklistComplete({
    required String searchQuery,
    required List<String> finalPackageCodes,
    String? patientType,
  }) {
    recordSignal(InteractionSignal(
      signalType: 'session_complete',
      featureSource: 'manual_cart',
      searchQuery: searchQuery,
      userSelectedCodes: finalPackageCodes,
      patientType: patientType,
    ));
  }
}

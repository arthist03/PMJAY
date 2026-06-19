/// Represents a single user interaction signal for AI learning.
///
/// Captures behavioral data ONLY — no patient information is stored.
/// Signals track what the AI suggested versus what the user actually chose,
/// enabling the system to learn and improve recommendations over time.
class InteractionSignal {
  /// Type of signal event.
  /// Values: 'ai_suggested', 'user_selected', 'user_added',
  ///         'user_removed', 'session_complete', 'session_abandoned'
  final String signalType;

  /// Which feature generated this signal.
  /// Values: 'smart_search', 'interactive_ssp', 'pro_ssp', 'ocr', 'manual_cart'
  final String featureSource;

  /// The original search query or input that started the flow.
  final String searchQuery;

  /// Package codes the AI recommended.
  final List<String> aiSuggestedCodes;

  /// Package codes the user actually selected/kept.
  final List<String> userSelectedCodes;

  /// Package codes the user added manually (not in AI suggestions).
  final List<String> userAddedCodes;

  /// Package codes the user removed from AI suggestions.
  final List<String> userRemovedCodes;

  /// Patient type context (Adult/Pediatric) — not patient identity.
  final String? patientType;

  /// Scheme context (MAA Yojana / PMJAY).
  final String? scheme;

  /// Extra context (step number, flow details, etc.).
  final Map<String, dynamic>? metadata;

  const InteractionSignal({
    required this.signalType,
    required this.featureSource,
    required this.searchQuery,
    this.aiSuggestedCodes = const [],
    this.userSelectedCodes = const [],
    this.userAddedCodes = const [],
    this.userRemovedCodes = const [],
    this.patientType,
    this.scheme,
    this.metadata,
  });

  /// Convert to Firestore-compatible map.
  Map<String, dynamic> toMap() {
    return {
      'signalType': signalType,
      'featureSource': featureSource,
      'searchQuery': searchQuery,
      if (aiSuggestedCodes.isNotEmpty) 'aiSuggestedCodes': aiSuggestedCodes,
      if (userSelectedCodes.isNotEmpty) 'userSelectedCodes': userSelectedCodes,
      if (userAddedCodes.isNotEmpty) 'userAddedCodes': userAddedCodes,
      if (userRemovedCodes.isNotEmpty) 'userRemovedCodes': userRemovedCodes,
      if (patientType != null) 'patientType': patientType,
      if (scheme != null) 'scheme': scheme,
      if (metadata != null && metadata!.isNotEmpty) 'metadata': metadata,
    };
  }

  /// Create from Firestore document data.
  factory InteractionSignal.fromMap(Map<String, dynamic> map) {
    return InteractionSignal(
      signalType: map['signalType'] ?? '',
      featureSource: map['featureSource'] ?? '',
      searchQuery: map['searchQuery'] ?? '',
      aiSuggestedCodes: List<String>.from(map['aiSuggestedCodes'] ?? []),
      userSelectedCodes: List<String>.from(map['userSelectedCodes'] ?? []),
      userAddedCodes: List<String>.from(map['userAddedCodes'] ?? []),
      userRemovedCodes: List<String>.from(map['userRemovedCodes'] ?? []),
      patientType: map['patientType'],
      scheme: map['scheme'],
      metadata: map['metadata'] is Map<String, dynamic>
          ? map['metadata'] as Map<String, dynamic>
          : null,
    );
  }

  @override
  String toString() =>
      'InteractionSignal($signalType, $featureSource, query: "$searchQuery", '
      'ai: ${aiSuggestedCodes.length}, selected: ${userSelectedCodes.length}, '
      'added: ${userAddedCodes.length}, removed: ${userRemovedCodes.length})';
}

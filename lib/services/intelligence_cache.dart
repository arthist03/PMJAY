import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../utils/app_logger.dart';

/// A popular package entry derived from aggregated interaction signals.
class PopularPackage {
  final String code;
  final int selectedCount;
  final int addedCount;
  final int removedCount;

  const PopularPackage({
    required this.code,
    required this.selectedCount,
    this.addedCount = 0,
    this.removedCount = 0,
  });

  /// Net "popularity" score: selections + manual adds − removals.
  double get score => (selectedCount + addedCount * 1.5) - (removedCount * 0.5);

  factory PopularPackage.fromJson(Map<String, dynamic> json) {
    return PopularPackage(
      code: json['code'] ?? '',
      selectedCount: json['selected'] ?? 0,
      addedCount: json['added'] ?? 0,
      removedCount: json['removed'] ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'code': code,
        'selected': selectedCount,
        'added': addedCount,
        'removed': removedCount,
      };
}

/// Local intelligence cache that reads aggregated signal data
/// from Firestore and provides boost hints for search scoring.
///
/// Refreshes every 6 hours (or on first access after cold start).
/// Stores in SharedPreferences for instant startup reads.
class IntelligenceCache {
  static const String _cacheKey = 'intelligence_cache_v1';
  static const String _cacheTimestampKey = 'intelligence_cache_ts';
  static const Duration _cacheTTL = Duration(hours: 6);
  static const int _maxCachedTerms = 500;

  static final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  /// In-memory cache: normalized term → list of popular packages.
  static Map<String, List<PopularPackage>> _cache = {};
  static bool _initialized = false;

  /// Initialize cache from local storage, then refresh from Firestore if stale.
  static Future<void> initialize() async {
    if (_initialized) return;

    try {
      // 1. Load from SharedPreferences (instant)
      final prefs = await SharedPreferences.getInstance();
      final cached = prefs.getString(_cacheKey);
      if (cached != null && cached.isNotEmpty) {
        _loadFromJson(cached);
        AppLogger.log(
            '🧠 IntelligenceCache loaded from local: ${_cache.length} terms');
      }

      // 2. Check if cache is stale
      final lastTs = prefs.getInt(_cacheTimestampKey) ?? 0;
      final age = DateTime.now().millisecondsSinceEpoch - lastTs;
      if (age > _cacheTTL.inMilliseconds || _cache.isEmpty) {
        await _refreshFromFirestore();
      }
    } catch (e) {
      AppLogger.log('⚠️ IntelligenceCache init error: $e');
    }

    _initialized = true;
  }

  /// Force refresh the cache from Firestore.
  static Future<void> refresh() async {
    await _refreshFromFirestore();
  }

  /// Get boost package codes for a given search query.
  ///
  /// Returns a list of (code, score) pairs sorted by score descending.
  /// The caller can use these to boost search result ranking.
  static List<PopularPackage> getBoosts(String query) {
    if (_cache.isEmpty || query.trim().isEmpty) return [];

    final terms = _normalizeToTerms(query);
    final merged = <String, PopularPackage>{};

    for (final term in terms) {
      final packages = _cache[term];
      if (packages == null) continue;

      for (final pkg in packages) {
        if (merged.containsKey(pkg.code)) {
          final existing = merged[pkg.code]!;
          merged[pkg.code] = PopularPackage(
            code: pkg.code,
            selectedCount: existing.selectedCount + pkg.selectedCount,
            addedCount: existing.addedCount + pkg.addedCount,
            removedCount: existing.removedCount + pkg.removedCount,
          );
        } else {
          merged[pkg.code] = pkg;
        }
      }
    }

    final results = merged.values.toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    // Return top 20 max
    return results.take(20).toList();
  }

  /// Get popular package codes as a simple list (for AI prompt injection).
  static List<String> getPopularCodes(String query) {
    return getBoosts(query)
        .where((p) => p.score > 2) // Only sufficiently popular
        .map((p) => p.code)
        .toList();
  }

  // ──────────────────────────────────────────────
  //  Internal: Firestore → Local Cache
  // ──────────────────────────────────────────────

  static Future<void> _refreshFromFirestore() async {
    try {
      final snapshot = await _firestore
          .collection('signal_aggregates')
          .orderBy('totalSessions', descending: true)
          .limit(_maxCachedTerms)
          .get();

      if (snapshot.docs.isEmpty) {
        AppLogger.log('🧠 IntelligenceCache: no aggregates found (empty)');
        return;
      }

      final newCache = <String, List<PopularPackage>>{};

      for (final doc in snapshot.docs) {
        final data = doc.data();
        final term = (data['term'] ?? '').toString().toLowerCase().trim();
        if (term.isEmpty) continue;

        final packages = data['packages'];
        if (packages is! Map<String, dynamic>) continue;

        final list = <PopularPackage>[];
        for (final entry in packages.entries) {
          final code = entry.key;
          final stats = entry.value;
          if (stats is! Map<String, dynamic>) continue;

          list.add(PopularPackage(
            code: code,
            selectedCount: (stats['selected'] ?? 0) as int,
            addedCount: (stats['added'] ?? 0) as int,
            removedCount: (stats['removed'] ?? 0) as int,
          ));
        }

        // Sort by score and keep top 10 per term
        list.sort((a, b) => b.score.compareTo(a.score));
        newCache[term] = list.take(10).toList();
      }

      _cache = newCache;

      // Persist to SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_cacheKey, _toJson());
      await prefs.setInt(
          _cacheTimestampKey, DateTime.now().millisecondsSinceEpoch);

      AppLogger.log(
          '🧠 IntelligenceCache refreshed from Firestore: ${_cache.length} terms');
    } catch (e) {
      AppLogger.log('⚠️ IntelligenceCache refresh error: $e');
    }
  }

  // ──────────────────────────────────────────────
  //  Serialization
  // ──────────────────────────────────────────────

  static String _toJson() {
    final map = <String, dynamic>{};
    for (final entry in _cache.entries) {
      map[entry.key] = entry.value.map((p) => p.toJson()).toList();
    }
    return jsonEncode(map);
  }

  static void _loadFromJson(String json) {
    try {
      final decoded = jsonDecode(json) as Map<String, dynamic>;
      _cache = {};
      for (final entry in decoded.entries) {
        final list = (entry.value as List<dynamic>)
            .map((e) => PopularPackage.fromJson(e as Map<String, dynamic>))
            .toList();
        _cache[entry.key] = list;
      }
    } catch (e) {
      AppLogger.log('⚠️ IntelligenceCache JSON parse error: $e');
      _cache = {};
    }
  }

  // ──────────────────────────────────────────────
  //  Query normalization
  // ──────────────────────────────────────────────

  static final RegExp _splitRegExp = RegExp(r'[^a-z0-9]+');

  static const Set<String> _stopWords = {
    'patient', 'has', 'a', 'history', 'of', 'with', 'is', 'suffering', 'from',
    'the', 'and', 'in', 'on', 'at', 'to', 'for', 'who', 'presented',
    'complaining', 'old', 'year', 'male', 'female', 'was', 'admitted',
    'diagnosed', 'known', 'case', 'having', 'surgery', 'procedure',
  };

  /// Break a query into meaningful normalized terms.
  static List<String> _normalizeToTerms(String query) {
    return query
        .toLowerCase()
        .split(_splitRegExp)
        .where((t) => t.length >= 3 && !_stopWords.contains(t))
        .toList();
  }

}
